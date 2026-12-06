"""Synchronize Numblop achievement drafts using the App Store Connect API."""

import argparse
import base64
import hashlib
import io
import json
import os
import re
import sys
import time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from email.utils import parsedate_to_datetime
from pathlib import Path
from threading import local
from urllib.parse import parse_qs, urljoin, urlsplit

import requests
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.asymmetric.utils import decode_dss_signature
from PIL import Image, ImageCms


ROOT = Path(__file__).resolve().parent.parent
API = "https://api.appstoreconnect.apple.com"
BUNDLE_ID = "cz.gutcloud.numblop"
ACHIEVEMENTS = "gameCenterAchievements"
VERSIONS = "gameCenterAchievementVersions"
LOCALIZATIONS = "gameCenterAchievementLocalizations"
IMAGES = "gameCenterAchievementImages"
EDITABLE = {"PREPARE_FOR_SUBMISSION", "REJECTED", "DEVELOPER_REJECTED"}
PUBLISHED = {"LIVE", "REPLACED_WITH_NEW_VERSION"}
POINTS_PER_ACHIEVEMENT = 100
TOTAL_POINTS = 1000
MAX_ACHIEVEMENTS = 100
MAX_TITLE_LENGTH = 30
IMAGE_SIZE = (1024, 1024)
IMAGE_DPI = (72, 72)
RETRYABLE = {408, 429, 500, 502, 503, 504}


class SyncError(Exception):
    pass


class ApiError(SyncError):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


def token(key, key_id, issuer, now):
    def encode(value):
        return base64.urlsafe_b64encode(value).rstrip(b"=")

    def encode_json(value):
        return encode(json.dumps(value, separators=(",", ":")).encode("utf-8"))

    header = encode_json({"alg": "ES256", "kid": key_id, "typ": "JWT"})
    payload = encode_json({"iss": issuer, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"})
    message = header + b"." + payload
    r, s = decode_dss_signature(key.sign(message, ec.ECDSA(hashes.SHA256())))
    signature = encode(r.to_bytes(32, "big") + s.to_bytes(32, "big"))
    return (message + b"." + signature).decode("ascii")


def retry_delay(value, attempt):
    if value:
        try:
            seconds = int(value)
        except ValueError:
            try:
                seconds = parsedate_to_datetime(value).timestamp() - time.time()
            except (ValueError, TypeError, OverflowError):
                seconds = 2 ** attempt
        return min(120, max(1, seconds))
    return 2 ** attempt


class Client:
    def __init__(self, key, key_id, issuer, apply):
        self.key = key
        self.key_id = key_id
        self.issuer = issuer
        self.apply = apply
        self.connections = local()

    def session(self, name):
        session = getattr(self.connections, name, None)
        if session is None:
            session = requests.Session()
            setattr(self.connections, name, session)
        return session

    def request(self, path, method="GET", body=None):
        url = urljoin(API, path)
        parsed = urlsplit(url)
        if parsed.scheme != "https" or parsed.netloc != urlsplit(API).netloc:
            raise SyncError("Invalid App Store Connect API host.")
        if method != "GET" and not self.apply:
            raise SyncError("Dry-run attempted a write.")
        if method == "DELETE" and not re.fullmatch(r"/v2/gameCenterAchievementImages/[^/]+", parsed.path):
            raise SyncError("Deletion is restricted to editable achievement image reservations.")

        description = f"{method} {parsed.path}"
        for attempt in range(5):
            auth = token(self.key, self.key_id, self.issuer, int(time.time()))
            try:
                response = self.session("api").request(
                    method, url, json=body, timeout=(15, 60), allow_redirects=False,
                    headers={"Authorization": f"Bearer {auth}"},
                )
            except (requests.Timeout, requests.ConnectionError):
                if method == "GET" and attempt < 4:
                    time.sleep(retry_delay(None, attempt))
                    continue
                raise SyncError(f"{description}: connection interrupted. Rerun to reconcile the server state.") from None
            if response.status_code == 204:
                return None
            if 200 <= response.status_code < 300:
                return response.json()
            status = response.status_code
            if attempt < 4 and (status == 429 or (method == "GET" and status in RETRYABLE)):
                time.sleep(retry_delay(response.headers.get("Retry-After"), attempt))
                continue
            try:
                error = next(iter(response.json().get("errors", [])), {})
                detail = re.sub(r"https?://\S+", "[URL]", str(error.get("detail", "")))
                reason = f" {error.get('code', '')}: {detail}" if error else ""
            except (ValueError, AttributeError):
                reason = ""
            raise ApiError(status, f"{description}: HTTP {status}.{reason}")
        raise AssertionError("Exceeded API request attempts")

    def list(self, path):
        items, included, visited = [], {}, set()
        while path:
            if path in visited:
                raise SyncError("App Store Connect returned circular pagination.")
            visited.add(path)
            page = self.request(path)
            items.extend(page["data"])
            included.update({(item["type"], item["id"]): item for item in page.get("included", [])})
            path = page.get("links", {}).get("next")
        return items, included

    def put_asset(self, operation, chunk):
        url = urlsplit(operation["url"])
        if not self.apply or url.scheme != "https" or not url.hostname or operation["method"] != "PUT":
            raise SyncError("Unexpected achievement image upload operation.")
        headers = {item["name"]: item["value"] for item in operation.get("requestHeaders", [])}
        for attempt in range(5):
            try:
                response = self.session("assets").put(
                    operation["url"], headers=headers, data=chunk, timeout=(15, 90), allow_redirects=False,
                )
            except (requests.Timeout, requests.ConnectionError):
                if attempt == 4:
                    raise SyncError("Image upload interrupted. Rerun to resume.") from None
                time.sleep(retry_delay(None, attempt))
                continue
            if 200 <= response.status_code < 300:
                return
            if response.status_code not in RETRYABLE or attempt == 4:
                raise ApiError(response.status_code, f"Image upload failed with HTTP {response.status_code}.")
            time.sleep(retry_delay(response.headers.get("Retry-After"), attempt))


def relationship(type_name, resource_id):
    return {"data": {"type": type_name, "id": resource_id}}


def update(client, type_name, resource_id, attributes):
    client.request(f"/v2/{type_name}/{resource_id}", "PATCH", {"data": {
        "type": type_name, "id": resource_id, "attributes": attributes,
    }})


def create(client, type_name, relationships, attributes=None):
    data = {"type": type_name, "relationships": relationships}
    if attributes is not None:
        data["attributes"] = attributes
    return client.request(f"/v2/{type_name}", "POST", {"data": data})["data"]


def create_achievement(client, game_id, entry):
    inline = {"type": VERSIONS, "id": "${version}"}
    response = client.request(f"/v2/{ACHIEVEMENTS}", "POST", {
        "data": {
            "type": ACHIEVEMENTS,
            "attributes": desired_metadata(entry) | {"vendorIdentifier": entry["id"]},
            "relationships": {
                "gameCenterDetail": relationship("gameCenterDetails", game_id),
                "versions": {"data": [inline]},
            },
        },
        "included": [inline],
    })
    for item in response.get("included", []):
        if item["type"] == VERSIONS and item["id"] != inline["id"]:
            return item
    achievement_id = response["data"]["id"]
    for attempt in range(4):
        versions, _ = client.list(f"/v2/{ACHIEVEMENTS}/{achievement_id}/versions?limit=200")
        if draft := next((version for version in versions if version["attributes"]["state"] in EDITABLE), None):
            return draft
        time.sleep(2 ** attempt)
    raise SyncError("Apple created the achievement, but its draft is not ready. Rerun to reconcile it.")


def load_catalog(path, asset_root):
    entries = json.loads(path.read_text(encoding="utf-8-sig"))
    seen = set()
    if not entries or len(entries) > MAX_ACHIEVEMENTS:
        raise SyncError(f"The catalog must contain between 1 and {MAX_ACHIEVEMENTS} achievements.")
    for entry in entries:
        entry_id = entry["id"]
        if entry_id in seen or not re.fullmatch(r"numblop_[A-Za-z0-9_]{1,92}", entry_id):
            raise SyncError(f"Duplicate or invalid Game Center ID {entry_id!r}.")
        seen.add(entry_id)
        points = entry["points"]
        if type(points) is not int or not 0 <= points <= POINTS_PER_ACHIEVEMENT:
            raise SyncError(f"{entry_id}: Apple permits 0 to {POINTS_PER_ACHIEVEMENT} points per achievement.")
        locales = set()
        for item in entry["localizations"]:
            locale = item["locale"]
            if locale in locales or not all(item[field].strip() for field in (
                "locale", "name", "beforeEarnedDescription", "afterEarnedDescription"
            )):
                raise SyncError(f"{entry_id}: missing or duplicate localization {locale!r}.")
            if len(item["name"]) > MAX_TITLE_LENGTH:
                raise SyncError(f"{entry_id} ({locale}): Game Center titles must fit {MAX_TITLE_LENGTH} characters.")
            locales.add(locale)
        if not locales or not entry["referenceName"].strip():
            raise SyncError(f"{entry_id}: achievement metadata is incomplete.")
        source = (asset_root / entry["icon"]).resolve()
        if not source.is_relative_to(asset_root.resolve()) or not source.is_file():
            raise SyncError(f"{entry_id}: artwork is missing or outside the asset directory.")
        entry["artwork"] = convert_image(source, entry_id)
    if sum(item["points"] for item in entries) > TOTAL_POINTS:
        raise SyncError(f"The Numblop catalog exceeds Apple's {TOTAL_POINTS}-point budget.")
    return entries


def convert_image(path, identifier):
    with Image.open(path) as source:
        image = source.convert("RGBA")
        profile = ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB"))
        if embedded := source.info.get("icc_profile"):
            image = ImageCms.profileToProfile(image, io.BytesIO(embedded), profile, outputMode="RGBA")
        if image.size != IMAGE_SIZE:
            # Preserve aspect ratio and center artwork for Game Center's circular mask.
            scale = min(IMAGE_SIZE[0] / image.width, IMAGE_SIZE[1] / image.height)
            size = (max(1, round(image.width * scale)), max(1, round(image.height * scale)))
            image = image.resize(size, Image.Resampling.LANCZOS)
        if image.size != IMAGE_SIZE:
            canvas = Image.new("RGBA", IMAGE_SIZE)
            canvas.paste(image, ((canvas.width - image.width) // 2, (canvas.height - image.height) // 2))
            image = canvas
        # Name the canonical pixels instead of hashing PNG compression or the ICC creation timestamp.
        digest = hashlib.sha256(image.tobytes()).hexdigest()[:20]
        output = io.BytesIO()
        image.save(output, format="PNG", dpi=IMAGE_DPI, icc_profile=profile.tobytes(), optimize=True)
    return f"{identifier}_{digest}.png", output.getvalue()


def desired_metadata(entry):
    return {"referenceName": entry["referenceName"], "points": entry["points"],
            "showBeforeEarned": True, "repeatable": False}


def image_link(item):
    return (item.get("relationships", {}).get("image", {}).get("data") or {}).get("id")


def remote_state(client, version):
    return client.list(f"/v2/{VERSIONS}/{version['id']}/localizations?include=image&limit=200")


def remote_image(client, item, included):
    image_id = image_link(item)
    if not image_id:
        return None
    return included.get((IMAGES, image_id)) or client.request(f"/v2/{IMAGES}/{image_id}")["data"]


def image_state(image):
    return (image["attributes"].get("assetDeliveryState") or {}).get("state")


def image_matches(image, name):
    return image is not None and image["attributes"].get("fileName") == name


def image_current(image, name):
    return image_matches(image, name) and image_state(image) in {"UPLOAD_COMPLETE", "COMPLETE"}


def compare_locales(client, entry, items, included):
    remote_by_locale = {item["attributes"]["locale"]: item for item in items}
    for translation in entry["localizations"]:
        item = remote_by_locale.get(translation["locale"])
        if item is None:
            yield translation, None, translation, None, True
            continue
        changed = {key: value for key, value in translation.items()
                   if key != "locale" and item["attributes"].get(key) != value}
        image = remote_image(client, item, included)
        yield translation, item, changed, image, not image_current(image, entry["artwork"][0])


def plan_achievement(client, entry, remote):
    if remote is None:
        return {"entry": entry, "new": True, "delta": entry["points"]}
    current = remote["attributes"]
    plan = {"entry": entry, "remote": remote, "new": False, "delta": 0}
    if current.get("archived"):
        return plan | {"skip": "archived"}
    versions, _ = client.list(f"/v2/{ACHIEVEMENTS}/{remote['id']}/versions?limit=200")
    latest = max(versions, default=None, key=lambda item: item["attributes"].get("version", 0))
    state = latest["attributes"]["state"] if latest else None
    if state and state not in EDITABLE | {"LIVE"}:
        return plan | {"skip": f"Apple version is {state}"}
    changed = {key: value for key, value in desired_metadata(entry).items() if current.get(key) != value}
    if any(item["attributes"]["state"] in PUBLISHED for item in versions):
        if changed.pop("points", None) is not None:
            print(f"{entry['id']}: keeping {current['points']} points because the achievement is live.")
    plan["delta"] = changed.get("points", current["points"]) - current["points"]
    items, included = remote_state(client, latest) if latest else ([], {})
    locales = list(compare_locales(client, entry, items, included))
    draft_needed = latest is None or (state == "LIVE" and (
        changed or any(changes or image_needed for _, _, changes, _, image_needed in locales)
    ))
    return plan | {"version": latest, "draft_needed": draft_needed, "changes": changed, "locales": locales}


def upload_parts(client, image, data):
    operations = sorted(image["attributes"].get("uploadOperations") or [], key=lambda operation: operation["offset"])
    offset = 0
    for operation in operations:
        length = operation["length"]
        if operation["offset"] != offset or length <= 0 or offset + length > len(data):
            raise SyncError("Apple returned an invalid achievement image upload range.")
        offset += length
    if offset != len(data):
        raise SyncError("Apple returned incomplete upload operations for the achievement image.")
    for operation in operations:
        start = operation["offset"]
        client.put_asset(operation, data[start:start + operation["length"]])
    update(client, IMAGES, image["id"], {"uploaded": True})


def expired_reservation(image):
    operations = image["attributes"].get("uploadOperations") or []
    for operation in operations:
        expires = parse_qs(urlsplit(operation["url"]).query).get("Expires", [""])[0]
        if expires.isdigit() and int(expires) <= time.time():
            return True
    return False


def sync_image(client, localization_id, current, artwork):
    name, data = artwork
    if current:
        state = image_state(current)
        if state == "UPLOAD_COMPLETE":
            # A pending asset may become replaceable once processing finishes.
            return "processing"
        if (not image_matches(current, name) or state == "FAILED" or expired_reservation(current)
                or current["attributes"].get("fileSize") != len(data)):
            client.request(f"/v2/{IMAGES}/{current['id']}", "DELETE")
            current = None
    if current is None:
        current = create(client, IMAGES, {"localization": relationship(LOCALIZATIONS, localization_id)},
                         {"fileName": name, "fileSize": len(data)})
    upload_parts(client, current, data)
    return "uploaded"


def sync_plan(client, game_id, plan):
    entry = plan["entry"]
    entry_id = entry["id"]
    if reason := plan.get("skip"):
        print(f"{entry_id}: skipped ({reason}).", flush=True)
        return
    if plan["new"]:
        print(f"{entry_id}: {'create' if client.apply else 'would create'} achievement with "
              f"{len(entry['localizations'])} localizations and their badges.", flush=True)
        if not client.apply:
            return
        version = create_achievement(client, game_id, entry)
        locales = compare_locales(client, entry, [], {})
    else:
        locales = plan["locales"]
        counts = Counter()
        for _, item, changes, image, image_needed in locales:
            if item is None:
                counts["new localizations"] += 1
            elif changes:
                counts["updated localizations"] += 1
            if image_needed:
                counts["badge uploads"] += 1
            elif image and image_state(image) == "UPLOAD_COMPLETE":
                counts["badges still processing"] += 1
        if plan["draft_needed"]:
            counts["new draft"] += 1
        if plan["changes"]:
            counts["metadata update"] += 1
        print(f"{entry_id}: " + (", ".join(f"{count} {label}" for label, count in counts.items())
                                  if counts else "in sync") + ".", flush=True)
        if not client.apply:
            return
        version = plan["version"]
        if plan["draft_needed"]:
            version = create(client, VERSIONS, {"achievement": relationship(ACHIEVEMENTS, plan["remote"]["id"])})
            items, included = remote_state(client, version)
            locales = compare_locales(client, entry, items, included)
        if plan["changes"]:
            update(client, ACHIEVEMENTS, plan["remote"]["id"], plan["changes"])

    for translation, item, changed, image, image_needed in locales:
        try:
            if item is None:
                item = create(client, LOCALIZATIONS, {"version": relationship(VERSIONS, version["id"])}, translation)
            elif changed:
                update(client, LOCALIZATIONS, item["id"], changed)
            if image_needed:
                state = sync_image(client, item["id"], image, entry["artwork"])
                if state == "processing":
                    print(f"  {translation['locale']}: waiting for Apple's previous badge upload to finish.", flush=True)
        except SyncError as error:
            raise SyncError(f"{entry_id} ({translation['locale']}): {error}") from None
    if plan["new"] or counts:
        print(f"{entry_id}: sent all editable metadata and image updates.", flush=True)


def synchronize(client, catalog, only, jobs=1):
    entries = [entry for entry in catalog if not only or entry["id"] == only]
    if not entries:
        raise SyncError(f"Unknown Game Center ID {only!r}.")
    apps, _ = client.list(f"/v1/apps?filter%5BbundleId%5D={BUNDLE_ID}")
    if len(apps) != 1 or apps[0]["attributes"].get("bundleId") != BUNDLE_ID:
        raise SyncError(f"Could not find exactly one App Store Connect app with bundle ID {BUNDLE_ID}.")
    app_id = apps[0]["id"]
    try:
        detail = client.request(f"/v1/apps/{app_id}/gameCenterDetail")["data"]
    except ApiError as error:
        if error.status != 404:
            raise
        detail = None
    current, _ = client.list(f"/v1/gameCenterDetails/{detail['id']}/{ACHIEVEMENTS}V2?limit=200") if detail else ([], {})
    by_vendor_id = {item["attributes"]["vendorIdentifier"]: item for item in current}
    for entry in entries:
        for old in current:
            attrs = old["attributes"]
            if entry["id"] not in by_vendor_id and attrs["vendorIdentifier"] != entry["id"] and (
                attrs["vendorIdentifier"] == entry["id"].removeprefix("numblop_")
                or attrs["referenceName"].casefold() == entry["referenceName"].casefold()
            ):
                raise SyncError(f"{entry['id']}: Apple already has a matching reference with ID "
                                f"{attrs['vendorIdentifier']!r}. Resolve the ID before importing a duplicate.")
    plans = [plan_achievement(client, entry, by_vendor_id.get(entry["id"])) for entry in entries]
    total = sum(item["attributes"]["points"] for item in current) + sum(plan["delta"] for plan in plans)
    count = len(current) + sum(plan["new"] for plan in plans)
    if total > TOTAL_POINTS or count > MAX_ACHIEVEMENTS:
        raise SyncError(f"Projected App Store Connect catalog is {count}/{MAX_ACHIEVEMENTS} achievements "
                        f"and {total}/{TOTAL_POINTS} points. No writes made.")
    print(f"{'Apply' if client.apply else 'Dry run'} for {BUNDLE_ID}. Projected total is "
          f"{count} achievements and {total}/{TOTAL_POINTS} points.", flush=True)
    if detail is None:
        print("Game Center detail will be created." if client.apply else "Would enable Game Center for this app.", flush=True)
        if client.apply:
            detail = client.request("/v1/gameCenterDetails", "POST", {"data": {
                "type": "gameCenterDetails", "relationships": {"app": relationship("apps", app_id)},
            }})["data"]
    game_id = detail["id"] if detail else None
    if not client.apply or jobs == 1:
        for plan in sorted(plans, key=lambda item: item["delta"] >= 0):
            sync_plan(client, game_id, plan)
        return

    # Decreases must land before increases, even when the projected total fits Apple's budget.
    for plan in plans:
        if plan["delta"] < 0:
            sync_plan(client, game_id, plan)
    remaining = [plan for plan in plans if plan["delta"] >= 0]
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        for start in range(0, len(remaining), jobs):
            futures = [pool.submit(sync_plan, client, game_id, plan) for plan in remaining[start:start + jobs]]
            for future in futures:
                future.result()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--dry-run", action="store_true", help="Compare with Apple without writing (default).")
    mode.add_argument("--apply", action="store_true", help="Create or update App Store Connect achievement drafts.")
    parser.add_argument("--only", metavar="ID", help="Synchronize a single achievement.")
    parser.add_argument("--jobs", type=int, choices=range(1, 7), default=4,
                        help="Concurrent achievements in apply mode (default: 4).")
    parser.add_argument("--catalog", type=Path, default=ROOT / "artifacts/game-center-achievements.json")
    parser.add_argument("--asset-root", type=Path, default=ROOT)
    arguments = parser.parse_args()
    try:
        names = ("ASC_API_KEY_PATH", "ASC_KEY_ID", "ASC_ISSUER_ID")
        if missing := [name for name in names if not os.environ.get(name)]:
            raise SyncError(f"Set the environment variables {', '.join(missing)}.")
        key_path = Path(os.environ["ASC_API_KEY_PATH"])
        if key_path.resolve().is_relative_to(ROOT):
            raise SyncError("Keep the App Store Connect private key outside the repository.")
        try:
            key = serialization.load_pem_private_key(key_path.read_bytes(), password=None)
        except (OSError, ValueError, TypeError):
            raise SyncError("Could not read the App Store Connect .p8 key from its external path.") from None
        if not isinstance(key, ec.EllipticCurvePrivateKey) or not isinstance(key.curve, ec.SECP256R1):
            raise SyncError("The App Store Connect key must be a P-256 EC private key for ES256.")
        client = Client(key, os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"], arguments.apply)
        catalog = load_catalog(arguments.catalog, arguments.asset_root)
        synchronize(client, catalog, arguments.only, jobs=arguments.jobs)
    except (SyncError, OSError, ValueError, KeyError) as error:
        print(f"Game Center synchronization stopped: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
