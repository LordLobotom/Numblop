#import <GameSave/GameSave.h>
#import <Foundation/Foundation.h>
#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

// The token is opaque and device-local. Binding survives sign-out and app restarts.
static bool account_matches(bool bind) {
    id token = NSFileManager.defaultManager.ubiquityIdentityToken;
    if (!token || ![[token class] conformsToProtocol:@protocol(NSSecureCoding)]) return false;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSData *saved = [defaults dataForKey:@"NumblopCloudOwner"];
    if (saved) {
        id owner = [NSKeyedUnarchiver unarchivedObjectOfClass:[token class] fromData:saved error:nullptr];
        return [token isEqual:owner];
    }
    if (!bind) return false;
    NSData *data = [NSKeyedArchiver archivedDataWithRootObject:token requiringSecureCoding:YES error:nullptr];
    if (!data) return false;
    [defaults setObject:data forKey:@"NumblopCloudOwner"];
    return true;
}

class NumblopCloud : public RefCounted {
    GDCLASS(NumblopCloud, RefCounted)
    id directory = nil;

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("supported"), &NumblopCloud::supported);
        ClassDB::bind_method(D_METHOD("enabled"), &NumblopCloud::enabled);
        ClassDB::bind_method(D_METHOD("enable", "value"), &NumblopCloud::enable);
        ClassDB::bind_method(D_METHOD("snapshot"), &NumblopCloud::snapshot);
        ClassDB::bind_method(D_METHOD("commit", "text"), &NumblopCloud::commit);
        ClassDB::bind_method(D_METHOD("close"), &NumblopCloud::close);
    }
public:
    bool supported() {
        if (@available(iOS 26.0, *)) return true;
        return false;
    }
    bool enabled() {
        return [NSUserDefaults.standardUserDefaults boolForKey:@"NumblopCloudEnabled"];
    }
    bool enable(bool value) {
        close();
        bool active = value && account_matches(true);
        [NSUserDefaults.standardUserDefaults setBool:active forKey:@"NumblopCloudEnabled"];
        return active;
    }
    void close() {
        if (@available(iOS 26.0, *)) [(GSSyncedDirectory *)directory close];
        directory = nil;
    }
    Dictionary snapshot() {
        Dictionary result;
        if (@available(iOS 26.0, *)) {
            if (!enabled() || !NSFileManager.defaultManager.ubiquityIdentityToken) return result;
            if (!account_matches(false)) {
                enable(false);
                return result;
            }
            if (!directory) {
                GSSyncedDirectory *opened = [GSSyncedDirectory openDirectoryForContainerIdentifier:@"iCloud.cz.gutcloud.numblop"];
                directory = opened;
                [opened finishSyncingWithCompletionHandler:^{}];
            }
            GSSyncedDirectoryState *state = [(GSSyncedDirectory *)directory directoryState];
            if (state.state == GSSyncStateSyncing) {
                result["pending"] = true;
                return result;
            }
            NSArray<NSURL *> *urls;
            if (state.state == GSSyncStateReady) urls = @[state.url];
            else if (state.state == GSSyncStateConflicted) urls = [state.conflictedVersions valueForKey:@"url"];
            else return result;
            Array versions;
            for (NSURL *url in urls) {
                NSURL *file = [url URLByAppendingPathComponent:@"progress.json"];
                NSError *error = nil;
                NSNumber *size = nil;
                if (![file getResourceValue:&size forKey:NSURLFileSizeKey error:&error]) {
                    if ([error.domain isEqual:NSCocoaErrorDomain] &&
                            (error.code == NSFileReadNoSuchFileError || error.code == NSFileNoSuchFileError)) continue;
                    return result;
                }
                if (size.unsignedLongLongValue > 1024 * 1024) return result;
                NSString *contents = [NSString stringWithContentsOfURL:file encoding:NSUTF8StringEncoding error:nullptr];
                if (!contents) return result;
                versions.append(String(contents.UTF8String));
            }
            if (account_matches(false)) result["versions"] = versions;
        }
        return result;
    }
    bool commit(const String &text) {
        if (@available(iOS 26.0, *)) {
            if (!directory || !enabled() || !account_matches(false)) return false;
            GSSyncedDirectory *opened = directory;
            GSSyncedDirectoryState *state = opened.directoryState;
            GSSyncedDirectoryVersion *winner = state.conflictedVersions.firstObject;
            NSURL *url = winner ? winner.url : state.url;
            if (!url || (!winner && state.state != GSSyncStateReady)) return false;
            NSString *contents = [NSString stringWithUTF8String:text.utf8().get_data()];
            NSURL *file = [url URLByAppendingPathComponent:@"progress.json"];
            if (![contents writeToURL:file atomically:YES encoding:NSUTF8StringEncoding error:nullptr]) return false;
            if (winner) [opened resolveConflictsWithVersion:winner];
            return true;
        }
        return false;
    }
};

static Ref<NumblopCloud> bridge;
static void initialize(ModuleInitializationLevel level) {
    if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
    GDREGISTER_CLASS(NumblopCloud);
    bridge.instantiate();
    Engine::get_singleton()->register_singleton("NumblopCloud", bridge.ptr());
}
static void terminate(ModuleInitializationLevel level) {
    if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
    bridge->close();
    Engine::get_singleton()->unregister_singleton("NumblopCloud");
    bridge.unref();
}
extern "C" GDExtensionBool GDE_EXPORT numblop_cloud_init(
        GDExtensionInterfaceGetProcAddress resolve, GDExtensionClassLibraryPtr library,
        GDExtensionInitialization *initialization) {
    GDExtensionBinding::InitObject init(resolve, library, initialization);
    init.register_initializer(initialize);
    init.register_terminator(terminate);
    init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return init.init();
}
