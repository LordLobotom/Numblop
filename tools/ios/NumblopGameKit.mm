#import <GameKit/GameKit.h>
#import <UIKit/UIKit.h>

#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

// GameKit and UIKit stay on the Apple main queue. Only immutable data crosses to Godot.
@interface GameKitSession : NSObject
@property(nonatomic, copy) NSString *player;
@property(nonatomic, strong) NSMutableArray<NSDictionary *> *results;
@property(nonatomic, strong) UIViewController *signInController;
@property(nonatomic) NSTimeInterval interactiveUntil;
@property(nonatomic) NSUInteger authenticationAttempt;
@property(nonatomic) BOOL active;
- (void)authenticate:(BOOL)interactive;
- (void)stop;
- (void)refreshPlayer;
- (NSDictionary *)drain;
- (void)report:(NSDictionary<NSString *, NSNumber *> *)progress
        player:(NSString *)player request:(int64_t)request;
@end

@implementation GameKitSession
- (instancetype)init {
    self = [super init];
    if (self) {
        _player = @"";
        _results = [NSMutableArray array];
    }
    return self;
}

- (void)refreshPlayer {
    GKLocalPlayer *local = GKLocalPlayer.localPlayer;
    NSString *identifier = (self.active && local.isAuthenticated) ? local.gamePlayerID : @"";
    @synchronized(self) {
        self.player = identifier ?: @"";
    }
}

- (void)presentSignIn {
    if (!self.signInController ||
        self.interactiveUntil < NSProcessInfo.processInfo.systemUptime ||
        UIApplication.sharedApplication.applicationState != UIApplicationStateActive) {
        return;
    }
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (scene.activationState != UISceneActivationStateForegroundActive ||
            ![scene isKindOfClass:UIWindowScene.class]) {
            continue;
        }
        UIViewController *root = ((UIWindowScene *)scene).keyWindow.rootViewController;
        if (root && !root.presentedViewController && root.view.window) {
            UIViewController *signIn = self.signInController;
            self.signInController = nil;
            self.interactiveUntil = 0;
            [root presentViewController:signIn animated:YES completion:nil];
            return;
        }
    }
}

- (void)authenticate:(BOOL)interactive {
    GKLocalPlayer *local = GKLocalPlayer.localPlayer;
    BOOL installHandler = !self.active;
    self.active = YES;
    [self refreshPlayer];
    if (interactive && !local.isAuthenticated) {
        self.interactiveUntil = NSProcessInfo.processInfo.systemUptime + 8;
        installHandler = self.signInController == nil;
        [self presentSignIn];
    }
    if (!installHandler) {
        return;
    }

    NSUInteger attempt = ++self.authenticationAttempt;
    __weak GameKitSession *weakSelf = self;
    local.authenticateHandler = ^(UIViewController *controller, NSError *) {
        dispatch_async(dispatch_get_main_queue(), ^{
            GameKitSession *session = weakSelf;
            if (!session || !session.active || session.authenticationAttempt != attempt) {
                return;
            }
            session.signInController = controller;
            [session refreshPlayer];
            [session presentSignIn];
        });
    };
}

- (void)stop {
    self.active = NO;
    ++self.authenticationAttempt;
    GKLocalPlayer.localPlayer.authenticateHandler = nil;
    self.signInController = nil;
    self.interactiveUntil = 0;
    [self refreshPlayer];
    @synchronized(self) {
        [self.results removeAllObjects];
    }
}

- (NSDictionary *)drain {
    @synchronized(self) {
        NSDictionary *snapshot = @{@"player": self.player, @"reports": [self.results copy]};
        [self.results removeAllObjects];
        return snapshot;
    }
}

- (void)finishRequest:(int64_t)request succeeded:(BOOL)succeeded {
    @synchronized(self) {
        [self.results addObject:@{@"request": @(request), @"ok": @(succeeded)}];
    }
}

- (void)report:(NSDictionary<NSString *, NSNumber *> *)progress
        player:(NSString *)player request:(int64_t)request {
    [self refreshPlayer];
    GKLocalPlayer *local = GKLocalPlayer.localPlayer;
    if (!self.active || !local.isAuthenticated || ![local.gamePlayerID isEqualToString:player] ||
        UIApplication.sharedApplication.applicationState != UIApplicationStateActive) {
        [self finishRequest:request succeeded:NO];
        return;
    }
    NSMutableArray<GKAchievement *> *achievements = [NSMutableArray array];
    for (NSString *identifier in progress) {
        GKAchievement *achievement = [[GKAchievement alloc] initWithIdentifier:identifier];
        achievement.percentComplete = progress[identifier].doubleValue;
        // Numblop shows its own trophy celebration, including during offline play.
        achievement.showsCompletionBanner = NO;
        [achievements addObject:achievement];
    }
    [GKAchievement reportAchievements:achievements withCompletionHandler:^(NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self refreshPlayer];
            if (self.active && [self.player isEqualToString:player]) {
                [self finishRequest:request succeeded:error == nil];
            }
        });
    }];
}
@end

class NumblopGameKit : public RefCounted {
    GDCLASS(NumblopGameKit, RefCounted)

    GameKitSession *session = [[GameKitSession alloc] init];

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("authenticate", "interactive"), &NumblopGameKit::authenticate);
        ClassDB::bind_method(D_METHOD("stop_authentication"), &NumblopGameKit::stop_authentication);
        ClassDB::bind_method(D_METHOD("poll"), &NumblopGameKit::poll);
        ClassDB::bind_method(D_METHOD("report_progress", "player", "progress", "request"), &NumblopGameKit::report_progress);
    }

public:
    void authenticate(bool interactive) {
        GameKitSession *state = session;
        dispatch_async(dispatch_get_main_queue(), ^{ [state authenticate:interactive]; });
    }

    void stop_authentication() {
        GameKitSession *state = session;
        dispatch_async(dispatch_get_main_queue(), ^{ [state stop]; });
    }

    Dictionary poll() {
        GameKitSession *state = session;
        dispatch_async(dispatch_get_main_queue(), ^{ [state refreshPlayer]; });
        NSDictionary *status = [state drain];
        Array reports;
        for (NSDictionary *item in status[@"reports"]) {
            Dictionary report;
            report["request"] = (int64_t)[item[@"request"] longLongValue];
            report["ok"] = (bool)[item[@"ok"] boolValue];
            reports.append(report);
        }
        Dictionary result;
        result["player"] = String([status[@"player"] UTF8String]);
        result["reports"] = reports;
        return result;
    }

    void report_progress(const String &player, const Dictionary &progress, int64_t request) {
        NSString *identifier = [NSString stringWithUTF8String:player.utf8().get_data()];
        NSMutableDictionary<NSString *, NSNumber *> *values = [NSMutableDictionary dictionary];
        Array keys = progress.keys();
        for (int64_t index = 0; index < keys.size(); ++index) {
            String key = keys[index];
            values[[NSString stringWithUTF8String:key.utf8().get_data()]] =
                @((int64_t)progress[key]);
        }
        GameKitSession *state = session;
        dispatch_async(dispatch_get_main_queue(), ^{
            [state report:values player:identifier request:request];
        });
    }
};

static Ref<NumblopGameKit> bridge;

static void initialize_gamekit(ModuleInitializationLevel level) {
    if (level == MODULE_INITIALIZATION_LEVEL_SCENE) {
        GDREGISTER_CLASS(NumblopGameKit);
        bridge.instantiate();
        Engine::get_singleton()->register_singleton("NumblopGameKit", bridge.ptr());
    }
}

static void release_gamekit(ModuleInitializationLevel level) {
    if (level == MODULE_INITIALIZATION_LEVEL_SCENE) {
        bridge->stop_authentication();
        Engine::get_singleton()->unregister_singleton("NumblopGameKit");
        bridge.unref();
    }
}

extern "C" GDExtensionBool GDE_EXPORT numblop_gamekit_init(
        GDExtensionInterfaceGetProcAddress resolve, GDExtensionClassLibraryPtr library,
        GDExtensionInitialization *initialization) {
    GDExtensionBinding::InitObject init(resolve, library, initialization);
    init.register_initializer(initialize_gamekit);
    init.register_terminator(release_gamekit);
    init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return init.init();
}
