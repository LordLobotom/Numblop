import base64
import importlib.util
import io
import json
import unittest
from pathlib import Path
from unittest.mock import Mock

from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.asymmetric.utils import encode_dss_signature
from PIL import Image


spec = importlib.util.spec_from_file_location(
    "game_center", Path(__file__).with_name("sync-game-center-achievements.py")
)
gc = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gc)

ENTRY = {
    "id": "numblop_first_steps", "referenceName": "First Steps", "points": 10,
    "artwork": ("numblop_first_steps_digest.png", b"image"),
    "localizations": [{"locale": "en-US", "name": "First Steps",
                       "beforeEarnedDescription": "Finish a series.", "afterEarnedDescription": "Finish a series."}],
}


class GameCenterTest(unittest.TestCase):
    def test_es256_signature_uses_jws_wire_format(self):
        def decode(value):
            return base64.urlsafe_b64decode(value + "=" * (-len(value) % 4))

        key = ec.generate_private_key(ec.SECP256R1())
        header, claims, signature = gc.token(key, "TESTKEY", "issuer", 1000).split(".")
        self.assertEqual(json.loads(decode(header)), {"alg": "ES256", "kid": "TESTKEY", "typ": "JWT"})
        self.assertEqual(json.loads(decode(claims)), {
            "iss": "issuer", "iat": 1000, "exp": 1600, "aud": "appstoreconnect-v1",
        })
        signature = decode(signature)
        self.assertEqual(len(signature), 64)
        key.public_key().verify(
            encode_dss_signature(int.from_bytes(signature[:32], "big"), int.from_bytes(signature[32:], "big")),
            f"{header}.{claims}".encode("ascii"), ec.ECDSA(hashes.SHA256()),
        )

    def test_badge_dimensions_color_and_stable_name(self):
        source = gc.ROOT / "store/achievements/first_steps.png"
        name, content = gc.convert_image(source, ENTRY["id"])
        self.assertEqual(gc.convert_image(source, ENTRY["id"])[0], name)
        with Image.open(io.BytesIO(content)) as badge:
            self.assertEqual(badge.size, (1024, 1024))
            self.assertEqual(badge.mode, "RGBA")
            self.assertGreaterEqual(badge.info["dpi"][0], 72)
            self.assertTrue(badge.info["icc_profile"])

    def test_title_limit_is_checked_before_contacting_apple(self):
        manifest = Mock()
        manifest.read_text.return_value = json.dumps([{
            "id": ENTRY["id"], "referenceName": ENTRY["referenceName"], "points": 10,
            "icon": "store/achievements/first_steps.png", "localizations": [
                ENTRY["localizations"][0] | {"name": "a" * 31},
            ],
        }])
        with self.assertRaisesRegex(gc.SyncError, "Game Center titles must fit 30 characters"):
            gc.load_catalog(manifest, gc.ROOT)

    def test_preview_has_client_write_guard(self):
        client = gc.Client(None, "test", "test", False)
        with self.assertRaisesRegex(gc.SyncError, "Dry-run attempted a write"):
            client.request("/v2/gameCenterAchievements", "POST")
        client.apply = True
        with self.assertRaisesRegex(gc.SyncError, "Deletion is restricted"):
            client.request("/v2/gameCenterAchievements/sample", "DELETE")

    def test_pagination_merges_included_assets(self):
        client = gc.Client(None, "test", "test", False)
        client.request = Mock(side_effect=[
            {"data": ["first"], "links": {"next": "/next"}},
            {"data": ["second"], "included": [{"type": gc.IMAGES, "id": "image"}]},
        ])
        records, included = client.list("/page")
        self.assertEqual(records, ["first", "second"])
        self.assertEqual(included[(gc.IMAGES, "image")]["id"], "image")

    def test_live_points_stay_fixed_when_a_draft_is_needed(self):
        client = Mock()
        client.list.side_effect = [
            ([{"id": "live", "attributes": {"state": "LIVE", "version": 1}}], {}),
            ([], {}),
        ]
        remote = {"id": "achievement", "attributes": gc.desired_metadata(ENTRY) | {"points": 8}}
        plan = gc.plan_achievement(client, ENTRY, remote)
        self.assertTrue(plan["draft_needed"])
        self.assertEqual(plan["delta"], 0)
        self.assertNotIn("points", plan["changes"])

    def test_creation_links_initial_version_with_apple_local_id_syntax(self):
        client = Mock()
        version = {"type": gc.VERSIONS, "id": "apple-version"}
        client.request.return_value = {"included": [version]}
        self.assertEqual(gc.create_achievement(client, "game", ENTRY), version)
        path, method, body = client.request.call_args.args
        self.assertEqual((path, method), ("/v2/gameCenterAchievements", "POST"))
        self.assertEqual(body["included"], [{"type": gc.VERSIONS, "id": "${version}"}])
        self.assertEqual(body["data"]["relationships"]["versions"]["data"], body["included"])

    def test_badge_upload_validates_all_byte_ranges_before_writing(self):
        client = Mock()
        image = {"id": "image", "attributes": {"uploadOperations": [
            {"offset": 1, "length": 4}, {"offset": 0, "length": 2},
        ]}}
        with self.assertRaisesRegex(gc.SyncError, "invalid achievement image upload range"):
            gc.upload_parts(client, image, b"image")
        client.put_asset.assert_not_called()
        client.request.assert_not_called()

    def test_in_sync_draft_writes_nothing_in_apply_mode(self):
        client = Mock(apply=True)
        artwork = {"id": "image", "attributes": {
            "fileName": ENTRY["artwork"][0], "assetDeliveryState": {"state": "COMPLETE"},
        }}
        client.list.side_effect = [
            ([{"id": "draft", "attributes": {"state": "PREPARE_FOR_SUBMISSION", "version": 1}}], {}),
            ([{"id": "locale", "attributes": ENTRY["localizations"][0],
               "relationships": {"image": {"data": {"id": "image"}}}}], {(gc.IMAGES, "image"): artwork}),
        ]
        remote = {"id": "achievement", "attributes": gc.desired_metadata(ENTRY)}
        gc.sync_plan(client, "game", gc.plan_achievement(client, ENTRY, remote))
        client.request.assert_not_called()
        client.put_asset.assert_not_called()

    def test_editable_draft_updates_only_changed_text(self):
        client = Mock(apply=True)
        version = {"id": "draft", "attributes": {"state": "PREPARE_FOR_SUBMISSION", "version": 1}}
        artwork = {"id": "image", "attributes": {
            "fileName": ENTRY["artwork"][0], "assetDeliveryState": {"state": "COMPLETE"},
        }}
        locale = {
            "id": "locale", "attributes": ENTRY["localizations"][0] | {"name": "Old name"},
            "relationships": {"image": {"data": {"id": "image"}}},
        }
        client.list.side_effect = [([version], {}), ([locale], {(gc.IMAGES, "image"): artwork})]
        remote = {"id": "achievement", "attributes": gc.desired_metadata(ENTRY)}
        gc.sync_plan(client, "game", gc.plan_achievement(client, ENTRY, remote))
        client.request.assert_called_once_with(f"/v2/{gc.LOCALIZATIONS}/locale", "PATCH", {"data": {
            "type": gc.LOCALIZATIONS, "id": "locale", "attributes": {"name": "First Steps"},
        }})
        client.put_asset.assert_not_called()

    def test_remote_budget_includes_achievements_outside_numblop_catalog(self):
        client = Mock(apply=True)
        client.request.return_value = {"data": {"id": "game"}}
        current = [{"attributes": {"vendorIdentifier": f"other_{index}", "referenceName": f"Other {index}",
                                  "points": 100}} for index in range(10)]
        client.list.side_effect = [([{"id": "app", "attributes": {"bundleId": gc.BUNDLE_ID}}], {}), (current, {})]
        with self.assertRaisesRegex(gc.SyncError, "1010/1000 points. No writes made"):
            gc.synchronize(client, [ENTRY], None)
        client.request.assert_called_once_with("/v1/apps/app/gameCenterDetail")


if __name__ == "__main__":
    unittest.main()
