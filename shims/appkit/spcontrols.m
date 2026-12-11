// The on-screen controller, an iPhone Duo's alone (spwindow.m's sp_is_duo): SPControlModeOnScreen's input
// (spwindow.m's control modes), the phone held upright with the game in a landscape rect on top and this under it, as a handheld emulator lays itself
// out. #included at the end of the generated libspAppKit.m (gen_stubs.py EXTRA_INCLUDES), after spevent.m
// (the mouse and key events the trackpad surface posts) and spkeyboard.m (its keyboard button), and
// spwindow.m, whose sp_window_track_scene calls sp_controls_update from the client's event pump.
//
// Two surfaces, switched by the icon at the top middle (SPPadSurface, NSUserDefaults "sp_pad_surface"):
//  - Controller: a gamepad the game reads natively. The shim makes an extended gamepad with GameController's
//    own +controllerWithExtendedGamepad, sets its elements from the touches (sticks analog), and adds it to
//    what +[GCController controllers] and +current answer while the surface shows, posting connect and
//    disconnect as a real one would. The client reads controllers itself through GameController (as it
//    reads a DualSense: docs/internals/shims.md), so its gamepad mode, bindings and cursor all apply. The
//    game's gamepad setting (GamePadEnable) is seeded on once in each game's Config.wtf (sp_controls_seed),
//    unless a value is already there. NSUserDefaults "sp_pad_output" = "keys" sends keys instead (the stick
//    as W A S D, each button its key), in case a game build won't read the virtual pad.
//  - Keyboard and trackpad: a trackpad (one finger moves the cursor, a tap clicks, two fingers tap for a
//    right click and drag to turn the camera), click buttons, Escape, and the on-screen keyboard.
// The game rect keeps every touch it had in Direct mode (a tap is a click, a drag turns the camera).
// In landscape (SPControlModeOverlay) the same controller lies over the game, translucent, each control at
// its landscape anchor (lax, lay; the trackpad has none: there the game is the trackpad), its empty space
// passing touches through to the game; the edit bar's Landscape switch turns it off, leaving only ⚙.
//
// Layouts: three presets (Compact, Standard, Wide) for the sticks and, separately, for the buttons (sizes and
// spacing; by default wide sticks and compact buttons, which leaves the most of the pad for the camera), and
// any control dragged elsewhere in Edit mode (⚙), kept per screen size, so an iPhone Duo's inner and outer
// screens each keep their own. NSUserDefaults: sp_pad_layout_sticks_<w>x<h> and sp_pad_layout_buttons_<w>x<h>
// (the presets, 0-2) and
// sp_pad_pos_<w>x<h> ({control id: [x, y]}, moved centres as fractions of the controller's rect). Reset in
// the edit bar forgets that screen's moves. A control is a row in sp_pad_controls: a new control is a row,
// a new kind a case.

#if !TARGET_OS_VISION
#include <objc/runtime.h>

typedef NS_ENUM(NSInteger, SPPadLayout) {
    SPPadLayoutCompact = 0,
    SPPadLayoutStandard = 1,
    SPPadLayoutWide = 2,
};

typedef NS_ENUM(NSInteger, SPPadSurface) {
    SPPadSurfaceController = 0,
    SPPadSurfaceKeyboardTrackpad = 1,
};

typedef NS_ENUM(NSInteger, SPPadKind) {
    SPPadKindStick,     // a thumbstick (element: 'L' or 'R')
    SPPadKindButton,    // a gamepad button (element below), or its key
    SPPadKindDpad,      // one direction of the d-pad (element: 'u' 'd' 'l' 'r')
    SPPadKindTrackpad,  // the trackpad
    SPPadKindClick,     // a mouse button, held while touched (element: 0 left, 1 right)
    SPPadKindKey,       // a key, held while touched
    SPPadKindKeyboard,  // the on-screen keyboard
    SPPadKindSurface,   // the surface switch
    SPPadKindEdit,      // Edit mode on and off
};

// Gamepad buttons, by name in a control's element.
enum { SPGA = 1, SPGB, SPGX, SPGY, SPGL1, SPGR1, SPGL2, SPGR2, SPGMenu, SPGOptions, SPGL3, SPGR3 };

enum { SPSurfC = 1, SPSurfK = 2, SPSurfBoth = 3 };

// One control. Its centre is an anchor (fractions of the controller's rect) plus an offset in units of the
// preset's spacing, so a preset moves a cluster's buttons apart or together around one point. size is in
// units of the preset's button size (the trackpad's: fractions of the rect, w and h).
typedef struct {
    const char *ident;    // its key in the saved moves
    const char *label;    // text, or an SF Symbol name starting with '@'
    SPPadKind kind;
    int element;
    unsigned short mac;   // kVK_*: the key it sends with "sp_pad_output" = "keys" (0: none), or SPPadKindKey's
    const char *chars;
    int surfaces;
    CGFloat ax, ay, dx, dy, size, size_h;
    CGFloat lax, lay;     // the anchor in landscape (SPControlModeOverlay), over the game; -1: not there
} SPPadControl;

static const SPPadControl sp_pad_controls[] = {
    // Both surfaces: the switch at the top middle.
    {"surface", "@keyboard", SPPadKindSurface, 0, 0, "", SPSurfBoth, 0.50, 0.075, 0, 0, 0.72, 0, 0.5, 0.06},
    // Controller. The left stick sits left of the middle, its trigger bands (SPPadControlView's rings) around
    // it: each 1.3 times as wide as the stick's own ring (its edge to the knob's); dragged into one, or pressed
    // there with another finger, RT (inner) or LT (outer) is held, so a trigger combines with the face buttons
    // as Shift does with keys. The triggers have no buttons of their own; the bumpers are below. Menu and Options just
    // right of the surface switch; the face buttons Y X A B in a column down the right edge, the d-pad a
    // column of the same buttons just left of it, row for row (Up by Y, Left by X, Right by A, Down by B); the
    // right stick bottom middle (only with the edit bar's Camera on "right stick": by default the pad's empty
    // background is the right stick, SPPadView's camera surface); Edit in the bottom left corner.
    {"menu", "@line.3.horizontal", SPPadKindButton, SPGMenu, 0x35, "\x1b", SPSurfC, 0.50, 0.075, 1.05, 0, 0.6, 0, 0.5, 0.06},
    {"options", "@rectangle.on.rectangle", SPPadKindButton, SPGOptions, 0x2E, "m", SPSurfC, 0.50, 0.075, 1.85, 0, 0.6, 0, 0.5, 0.06},
    {"lstick", "", SPPadKindStick, 'L', 0, "", SPSurfC, 0.31, 0.50, 0, 0, 2.1, 0, 0.19, 0.7},
    {"y", "Y", SPPadKindButton, SPGY, 0x13, "2", SPSurfC, 0.93, 0.52, 0, -1.875, 1, 0, 0.955, 0.6},
    {"x", "X", SPPadKindButton, SPGX, 0x12, "1", SPSurfC, 0.93, 0.52, 0, -0.625, 1, 0, 0.955, 0.6},
    {"a", "A", SPPadKindButton, SPGA, 0x31, " ", SPSurfC, 0.93, 0.52, 0, 0.625, 1, 0, 0.955, 0.6},
    {"b", "B", SPPadKindButton, SPGB, 0x30, "\t", SPSurfC, 0.93, 0.52, 0, 1.875, 1, 0, 0.955, 0.6},
    {"up", "@arrowtriangle.up.fill", SPPadKindDpad, 'u', 0, "", SPSurfC, 0.93, 0.52, -1.3, -1.875, 1, 0, 0.955, 0.6},
    {"left", "@arrowtriangle.left.fill", SPPadKindDpad, 'l', 0, "", SPSurfC, 0.93, 0.52, -1.3, -0.625, 1, 0, 0.955, 0.6},
    {"right", "@arrowtriangle.right.fill", SPPadKindDpad, 'r', 0, "", SPSurfC, 0.93, 0.52, -1.3, 0.625, 1, 0, 0.955, 0.6},
    {"down", "@arrowtriangle.down.fill", SPPadKindDpad, 'd', 0, "", SPSurfC, 0.93, 0.52, -1.3, 1.875, 1, 0, 0.955, 0.6},
    {"rstick", "", SPPadKindStick, 'R', 0, "", SPSurfC, 0.58, 0.85, 0, 0, 1.5, 0, 0.66, 0.8},
    // The bumpers, for targeting (WoW's gamepad default: LB friendly, RB enemy), just left of the d-pad, in X's
    // and A's rows: soft green and soft red, a scope icon and their names.
    {"l1", "@scope", SPPadKindButton, SPGL1, 0x15, "4", SPSurfC, 0.93, 0.52, -2.45, -0.625, 0.8, 0, 0.955, 0.6},
    {"r1", "@scope", SPPadKindButton, SPGR1, 0x17, "5", SPSurfC, 0.93, 0.52, -2.45, 0.625, 0.8, 0, 0.955, 0.6},
    {"edit", "@gearshape.fill", SPPadKindEdit, 0, 0, "", SPSurfC, 0.06, 0.93, 0, 0, 0.55, 0, 0.44, 0.06},
    // Keyboard and trackpad.
    {"trackpad", "", SPPadKindTrackpad, 0, 0, "", SPSurfK, 0.50, 0.48, 0, 0, 0.92, 0.58, -1, -1},
    {"lclick", "@cursorarrow.click", SPPadKindClick, 0, 0, "", SPSurfK, 0.13, 0.88, 0, 0, 0.8, 0, 0.7, 0.9},
    {"edit_k", "@gearshape.fill", SPPadKindEdit, 0, 0, "", SPSurfK, 0.50, 0.88, 0, 0, 0.55, 0, 0.44, 0.06},
    {"keyboard", "@keyboard", SPPadKindKeyboard, 0, 0, "", SPSurfK, 0.32, 0.88, 0, 0, 0.7, 0, 0.78, 0.9},
    {"esc", "Esc", SPPadKindKey, 0, 0x35, "\x1b", SPSurfK, 0.68, 0.88, 0, 0, 0.7, 0, 0.86, 0.9},
    {"rclick", "@cursorarrow.click.2", SPPadKindClick, 1, 0, "", SPSurfK, 0.87, 0.88, 0, 0, 0.8, 0, 0.94, 0.9},
};
static const size_t sp_pad_count = sizeof sp_pad_controls / sizeof *sp_pad_controls;

// A preset's button size and spacing, in points, before the controller's own scale.
static void sp_pad_metrics(SPPadLayout layout, CGFloat *button, CGFloat *spacing) {
    switch (layout) {
    case SPPadLayoutCompact: *button = 50; *spacing = 50; break;
    case SPPadLayoutWide: *button = 62; *spacing = 78; break;
    default: *button = 58; *spacing = 62; break;
    }
}

static void sp_pad_say(NSString *s) {
    sp_stub_log([@"controls: " stringByAppendingString:s].UTF8String);
}

static SPPadSurface sp_pad_surface(void) {
    return [NSUserDefaults.standardUserDefaults integerForKey:@"sp_pad_surface"] == 1 ? SPPadSurfaceKeyboardTrackpad
                                                                                      : SPPadSurfaceController;
}

// The camera: "surface" (the default) makes the controller's empty background a floating right stick and
// hides the drawn one; "stick" keeps the drawn right stick and the background inert. The edit bar's Camera
// switch sets NSUserDefaults "sp_pad_camera".
static BOOL sp_pad_camera_surface(void) {
    NSString *v = [NSUserDefaults.standardUserDefaults stringForKey:@"sp_pad_camera"];
    return !v || ![v isEqualToString:@"stick"];
}

// Landscape (SPControlModeOverlay): the controls over the game, or "off": only the ⚙, to turn them on again.
static BOOL sp_pad_landscape_on(void) {
    return ![[NSUserDefaults.standardUserDefaults stringForKey:@"sp_pad_landscape"] isEqualToString:@"off"];
}

static BOOL sp_pad_overlay;  // the controller is laid over the game (landscape), not under it

static BOOL sp_pad_keys(void) {
    return [[NSUserDefaults.standardUserDefaults stringForKey:@"sp_pad_output"] isEqualToString:@"keys"];
}

// A key down or up, as a hardware keyboard's (spevent.m's sp_key), without the repeat.
static void sp_pad_key(unsigned short mac, const char *chars, BOOL down) {
    SPEvent *e = sp_event(down ? SPKeyDown : SPKeyUp);
    e->keyCode = mac;
    unichar fc = sp_function_char(mac);
    if (fc) {
        e->characters = e->charactersIgnoringModifiers = [NSString stringWithCharacters:&fc length:1];
        if (fc >= 0xF700) e->modifierFlags |= SPFunction;
    } else {
        e->characters = e->charactersIgnoringModifiers = @(chars ?: "");
    }
    sp_post(e);
}

// ---- the virtual gamepad

static GCController *sp_vpad;
static BOOL sp_trig[2][3];  // sp_vpad_trigger's: [LT, RT][button, band dragged into, band pressed]
static UIView *sp_lstick_view;  // the left stick, whose bands show what they hold
static BOOL sp_vpad_on;  // in what GameController answers, and connected
static IMP sp_gc_controllers_orig, sp_gc_current_orig;

static NSArray *sp_gc_controllers(id cls, SEL sel) {
    NSArray *a = ((NSArray * (*)(id, SEL)) sp_gc_controllers_orig)(cls, sel);
    if (!sp_vpad_on || !sp_vpad || [a containsObject:sp_vpad]) return a;
    return [(a ?: @[]) arrayByAddingObject:sp_vpad];
}

static GCController *sp_gc_current(id cls, SEL sel) {
    if (sp_vpad_on && sp_vpad) return sp_vpad;
    return ((GCController * (*)(id, SEL)) sp_gc_current_orig)(cls, sel);
}

static void sp_vpad_hook(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Method m = class_getClassMethod(GCController.class, @selector(controllers));
        if (m) sp_gc_controllers_orig = method_setImplementation(m, (IMP)sp_gc_controllers);
        m = class_getClassMethod(GCController.class, @selector(current));
        if (m) sp_gc_current_orig = method_setImplementation(m, (IMP)sp_gc_current);
        sp_pad_say([NSString stringWithFormat:@"GameController hooked (controllers %s, current %s)",
                    sp_gc_controllers_orig ? "yes" : "no", sp_gc_current_orig ? "yes" : "no"]);
    });
}

// Connects or disconnects the virtual pad, as a real one would come and go.
static void sp_vpad_set(BOOL on) {
    if (on && sp_pad_keys()) on = NO;
    if (on == sp_vpad_on) return;
    if (on && !sp_vpad) {
        sp_vpad = [GCController controllerWithExtendedGamepad];
        sp_vpad.playerIndex = GCControllerPlayerIndex1;
        sp_vpad_hook();
    }
    if (!sp_vpad) return;
    sp_vpad_on = on;
    // Released, so nothing stays held while it's away.
    if (!on) {
        GCExtendedGamepad *gp = sp_vpad.extendedGamepad;
        for (GCControllerButtonInput *b in @[gp.buttonA, gp.buttonB, gp.buttonX, gp.buttonY, gp.leftShoulder,
                                              gp.rightShoulder, gp.leftTrigger, gp.rightTrigger, gp.buttonMenu])
            [b setValue:0];
        [gp.buttonOptions setValue:0];
        [gp.dpad setValueForXAxis:0 yAxis:0];
        memset(sp_trig, 0, sizeof sp_trig);
        [gp.leftThumbstickButton setValue:0];
        [gp.rightThumbstickButton setValue:0];
        ((void (*)(id, SEL))objc_msgSend)(sp_lstick_view, sel_registerName("sp_paint_bands"));
        [gp.leftThumbstick setValueForXAxis:0 yAxis:0];
        [gp.rightThumbstick setValueForXAxis:0 yAxis:0];
    }
    [NSNotificationCenter.defaultCenter postNotificationName:on ? GCControllerDidConnectNotification
                                                                : GCControllerDidDisconnectNotification
                                                      object:sp_vpad];
    if (on) [NSNotificationCenter.defaultCenter postNotificationName:GCControllerDidBecomeCurrentNotification object:sp_vpad];
    sp_cursor_update();  // spevent.m: the look highlights hide while a gamepad is connected
    sp_pad_say(on ? @"virtual gamepad connected" : @"virtual gamepad disconnected");
}

static GCControllerButtonInput *sp_vpad_button(int element) {
    GCExtendedGamepad *gp = sp_vpad.extendedGamepad;
    switch (element) {
    case SPGA: return gp.buttonA;
    case SPGB: return gp.buttonB;
    case SPGX: return gp.buttonX;
    case SPGY: return gp.buttonY;
    case SPGL1: return gp.leftShoulder;
    case SPGR1: return gp.rightShoulder;
    case SPGL2: return gp.leftTrigger;
    case SPGR2: return gp.rightTrigger;
    case SPGMenu: return gp.buttonMenu;
    case SPGOptions: return gp.buttonOptions;
    case SPGL3: return gp.leftThumbstickButton;
    case SPGR3: return gp.rightThumbstickButton;
    }
    return nil;
}

// A trigger is held while any of its sources holds it, up when none does. which: 0 LT, 1 RT; source: 0 a
// button, 1 the left stick dragged into its band, 2 its band pressed on its own.
static void sp_vpad_trigger(int which, int source, BOOL down) {
    if (sp_trig[which][source] == down) return;
    BOOL before = sp_trig[which][0] || sp_trig[which][1] || sp_trig[which][2];
    sp_trig[which][source] = down;
    BOOL after = sp_trig[which][0] || sp_trig[which][1] || sp_trig[which][2];
    ((void (*)(id, SEL))objc_msgSend)(sp_lstick_view, sel_registerName("sp_paint_bands"));
    if (before == after) return;
    if (sp_pad_keys()) {
        sp_pad_key(which ? 0x16 : 0x14, which ? "6" : "3", after);
        return;
    }
    if (!sp_vpad_on) return;
    GCExtendedGamepad *gp = sp_vpad.extendedGamepad;
    [which ? gp.rightTrigger : gp.leftTrigger setValue:after ? 1 : 0];
}

static int sp_dpad_bits;  // 1 up, 2 down, 4 left, 8 right
static void sp_vpad_dpad(int element, BOOL down) {
    int bit = element == 'u' ? 1 : element == 'd' ? 2 : element == 'l' ? 4 : 8;
    sp_dpad_bits = down ? sp_dpad_bits | bit : sp_dpad_bits & ~bit;
    if (sp_pad_keys()) {
        static const unsigned short arrows[4] = {0x7E, 0x7D, 0x7B, 0x7C};
        int i = element == 'u' ? 0 : element == 'd' ? 1 : element == 'l' ? 2 : 3;
        sp_pad_key(arrows[i], "", down);
        return;
    }
    if (!sp_vpad_on) return;
    float x = (sp_dpad_bits & 8 ? 1 : 0) - (sp_dpad_bits & 4 ? 1 : 0);
    float y = (sp_dpad_bits & 1 ? 1 : 0) - (sp_dpad_bits & 2 ? 1 : 0);
    [sp_vpad.extendedGamepad.dpad setValueForXAxis:x yAxis:y];
}

// Each game's Config.wtf gets the gamepad on (GamePadEnable 1) once, unless it says otherwise already, so the
// virtual pad is read the first time it shows. Before the client reads it: this runs when the shim loads.
// Only on an iPhone Duo (known from an earlier launch: the hinge is seen once UIKit is up), and not with keys.
__attribute__((constructor)) static void sp_controls_seed(void) {
    if (!sp_is_duo() || sp_pad_keys()) return;
    NSString *docs = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents"];
    for (NSString *d in [NSFileManager.defaultManager contentsOfDirectoryAtPath:docs error:nil]) {
        if (![d hasPrefix:@"_"] || ![d hasSuffix:@"_"]) continue;
        NSString *config = [docs stringByAppendingPathComponent:[d stringByAppendingPathComponent:@"WTF/Config.wtf"]];
        NSString *text = [NSString stringWithContentsOfFile:config encoding:NSUTF8StringEncoding error:nil];
        if (!text || [text rangeOfString:@"SET GamePadEnable " options:NSCaseInsensitiveSearch].location != NSNotFound) continue;
        if (text.length && ![text hasSuffix:@"\n"]) text = [text stringByAppendingString:@"\n"];
        text = [text stringByAppendingString:@"SET GamePadEnable \"1\"\n"];
        BOOL ok = [text writeToFile:config atomically:YES encoding:NSUTF8StringEncoding error:nil];
        sp_stub_log([NSString stringWithFormat:@"controls: GamePadEnable %@ in %@/WTF/Config.wtf", ok ? @"set" : @"couldn't be set", d].UTF8String);
    }
}

// ---- the trackpad surface's mouse

// Moves the cursor by a finger's travel (UIKit points), as a laptop's trackpad does; while the client has
// the cursor frozen (the camera turning), the travel goes to it as motion.
static void sp_pad_mouse_by(CGFloat dx, CGFloat dy) {
    static const CGFloat gain = 1.7;
    CGSize s = sp_scene_rect().size;
    CGPoint p = CGPointMake(MIN(MAX(sp_pointer.x + dx * gain, 0), s.width - 1),
                            MIN(MAX(sp_pointer.y - dy * gain, 0), s.height - 1));
    if (sp_mouse_frozen) p = CGPointMake(sp_pointer.x + dx * gain, sp_pointer.y - dy * gain);
    sp_mouse_moved_to(p, sp_motion_type(), NO);
}

static void sp_pad_pointer(BOOL inside) {
    if (inside == sp_pointer_inside) return;
    sp_pointer_inside = inside;
    if (inside) {
        CGSize s = sp_scene_rect().size;
        if (sp_pointer.x <= 0 && sp_pointer.y <= 0) sp_pointer = CGPointMake(s.width / 2, s.height / 2);
        if (!sp_mouse_frozen) sp_mouse = sp_pointer;
    }
    sp_post(sp_event(inside ? SPMouseEntered : SPMouseExited));
    sp_cursor_update();
}

@class SPPadControlView;
@interface SPPadView : UIView
- (void)sp_toggle_edit;
- (void)sp_toggle_surface;
- (void)sp_show_surface;
- (void)sp_set_overlay:(BOOL)overlay;
- (void)sp_release_all;
- (void)sp_moved:(SPPadControlView *)v;
@end
static SPPadView *sp_pad;
static BOOL sp_pad_editing;

// ---- one control

@interface SPPadControlView : UIView
@property(nonatomic) const SPPadControl *control;
- (void)sp_release;
- (void)sp_refresh_icon;
@end

// A trigger band: an annulus (a circle's border) that holds its trigger while pressed on its own, and
// answers touches only on the annulus itself.
@interface SPPadBandView : UIView
@property(nonatomic) int which;  // 1 RT, 0 LT
- (void)sp_release;
@end
@implementation SPPadBandView {
    UITouch *_touch;
}
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)event {
    CGFloat outer = self.bounds.size.width / 2, inner = outer - self.layer.borderWidth;
    CGFloat d = hypot(p.x - outer, p.y - outer);
    return d >= inner && d <= outer;
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_touch || sp_pad_editing) return;
    _touch = touches.anyObject;
    sp_vpad_trigger(_which, 2, YES);
}
- (void)sp_end:(NSSet<UITouch *> *)touches {
    if (!_touch || ![touches containsObject:_touch]) return;
    _touch = nil;
    sp_vpad_trigger(_which, 2, NO);
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { [self sp_end:touches]; }
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { [self sp_end:touches]; }
- (void)sp_release {
    if (!_touch) return;
    _touch = nil;
    sp_vpad_trigger(_which, 2, NO);
}
@end

@implementation SPPadControlView {
    UILabel *_label;
    UIImageView *_icon;
    UILabel *_caption;          // a bumper's name under its icon
    UIColor *_base;             // a plain button's colour at rest
    UIView *_knob;
    SPPadBandView *_rings[2];   // the left stick's trigger bands: 0 RT (inner), 1 LT (outer)
    UILabel *_ring_labels[2];
    int _band;                  // the band the finger is in: 0 none, 1 RT, 2 LT
    NSTimeInterval _tap_at;     // a stick: when a quick tap on its knob last ended (0: none pending)
    BOOL _on_knob, _clicking;   // this touch began on the knob; it's a double tap's second, holding L3/R3
    UITouch *_touch, *_touch2;  // the trackpad's second finger
    CGPoint _grab, _last, _start;
    NSTimeInterval _began;
    BOOL _held, _moved, _two, _dragging_right;
    BOOL _dir[4];               // keys mode: the left stick's W A S D
}
static const unsigned short sp_pad_wasd[4] = {0x0D, 0x00, 0x01, 0x02};
static const char *sp_pad_wasd_chars[4] = {"w", "a", "s", "d"};

- (instancetype)initWithControl:(const SPPadControl *)c {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    _control = c;
    self.multipleTouchEnabled = c->kind == SPPadKindTrackpad;
    if (c->kind == SPPadKindStick) {
        self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
        self.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.25].CGColor;
        self.layer.borderWidth = 2;
        _knob = [[UIView alloc] init];
        _knob.userInteractionEnabled = NO;
        _knob.backgroundColor = [UIColor colorWithWhite:0.92 alpha:1];
        _knob.layer.shadowColor = UIColor.blackColor.CGColor;
        _knob.layer.shadowOpacity = 0.4;
        _knob.layer.shadowRadius = 4;
        _knob.layer.shadowOffset = CGSizeMake(0, 2);
        [self addSubview:_knob];
        if (c->element == 'L') {
            self.clipsToBounds = NO;
            for (int i = 0; i < 2; i++) {
                _rings[i] = [[SPPadBandView alloc] init];
                _rings[i].which = i ? 0 : 1;
                _ring_labels[i] = [[UILabel alloc] init];
                _ring_labels[i].text = i ? @"LT" : @"RT";
                _ring_labels[i].textAlignment = NSTextAlignmentCenter;
                _ring_labels[i].font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
                [_rings[i] addSubview:_ring_labels[i]];
                [self insertSubview:_rings[i] atIndex:0];
            }
            sp_lstick_view = self;
            [self sp_paint_bands];
        }
        return self;
    }
    if (c->kind == SPPadKindTrackpad) {
        self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
        self.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.18].CGColor;
        self.layer.borderWidth = 1.5;
        _label = [[UILabel alloc] init];
        _label.text = @"Trackpad · tap to click · two fingers: right-click, drag to turn";
        _label.numberOfLines = 2;
        _label.textColor = [UIColor colorWithWhite:1 alpha:0.3];
        _label.textAlignment = NSTextAlignmentCenter;
        _label.font = [UIFont systemFontOfSize:12];
        [self addSubview:_label];
        return self;
    }
    BOOL quiet = c->kind == SPPadKindSurface || c->kind == SPPadKindEdit;
    BOOL friendly = c->kind == SPPadKindButton && c->element == SPGL1, enemy = c->kind == SPPadKindButton && c->element == SPGR1;
    _base = friendly ? [UIColor colorWithRed:0.74 green:0.90 blue:0.76 alpha:1]
          : enemy ? [UIColor colorWithRed:0.97 green:0.77 blue:0.77 alpha:1]
          : [UIColor colorWithWhite:0.92 alpha:1];
    self.backgroundColor = quiet ? [UIColor colorWithWhite:1 alpha:0.16] : _base;
    self.layer.shadowColor = UIColor.blackColor.CGColor;
    self.layer.shadowOpacity = quiet ? 0 : 0.45;
    self.layer.shadowRadius = 4;
    self.layer.shadowOffset = CGSizeMake(0, 2);
    if (c->label[0] == '@') {
        _icon = [[UIImageView alloc] init];
        _icon.contentMode = UIViewContentModeScaleAspectFit;
        _icon.tintColor = quiet ? [UIColor colorWithWhite:1 alpha:0.9]
                        : friendly ? [UIColor colorWithRed:0.20 green:0.45 blue:0.26 alpha:1]
                        : enemy ? [UIColor colorWithRed:0.62 green:0.22 blue:0.22 alpha:1]
                        : [UIColor colorWithWhite:0.35 alpha:1];
        [self addSubview:_icon];
        if (friendly || enemy) {
            _caption = [[UILabel alloc] init];
            _caption.text = friendly ? @"LB" : @"RB";
            _caption.textColor = _icon.tintColor;
            _caption.textAlignment = NSTextAlignmentCenter;
            [self addSubview:_caption];
        }
        [self sp_refresh_icon];
    } else {
        _label = [[UILabel alloc] init];
        _label.text = @(c->label);
        _label.textColor = [UIColor colorWithWhite:0.35 alpha:1];
        _label.textAlignment = NSTextAlignmentCenter;
        _label.adjustsFontSizeToFitWidth = YES;
        _label.minimumScaleFactor = 0.5;
        [self addSubview:_label];
    }
    return self;
}

// The surface switch shows where it goes: the keyboard from the controller, the controller from the keyboard.
- (void)sp_refresh_icon {
    if (!_icon) return;
    NSString *name = @(_control->label + 1);
    if (_control->kind == SPPadKindSurface)
        name = sp_pad_surface() == SPPadSurfaceController ? @"keyboard" : @"gamecontroller.fill";
    _icon.image = [UIImage systemImageNamed:name];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize s = self.bounds.size;
    CGFloat d = MIN(s.width, s.height);
    self.layer.cornerRadius = _control->kind == SPPadKindTrackpad ? 16 : d / 2;
    if (_knob) {
        CGFloat k = d * 0.44;
        _knob.bounds = CGRectMake(0, 0, k, k);
        _knob.layer.cornerRadius = k / 2;
        if (!_touch || sp_pad_editing) _knob.center = CGPointMake(d / 2, d / 2);
        // Each band as wide as the stick's own ring (its edge to the knob's), an annulus drawn as a circle's border.
        CGFloat band = round((d - k) / 2 * 1.3);
        for (int i = 0; i < 2; i++) {
            if (!_rings[i]) continue;
            CGFloat outer = d / 2 + band * (i + 1);
            _rings[i].bounds = CGRectMake(0, 0, outer * 2, outer * 2);
            _rings[i].center = CGPointMake(d / 2, d / 2);
            _rings[i].layer.cornerRadius = outer;
            _rings[i].layer.borderWidth = band;
            _ring_labels[i].frame = CGRectMake(outer - 20, band / 2 - 8, 40, 16);
        }
    }
    if (_icon && _caption) {
        _icon.frame = CGRectMake(d * 0.3, d * 0.16, d * 0.4, d * 0.4);
        _caption.frame = CGRectMake(0, d * 0.58, d, d * 0.24);
        _caption.font = [UIFont systemFontOfSize:MAX(9, d * 0.2) weight:UIFontWeightBold];
    } else if (_icon) {
        _icon.frame = CGRectInset(self.bounds, d * 0.26, d * 0.26);
    }
    if (_label && _control->kind == SPPadKindTrackpad) {
        _label.frame = CGRectInset(self.bounds, 16, 8);
    } else if (_label) {
        _label.frame = CGRectInset(self.bounds, d * 0.1, 0);
        _label.font = [UIFont systemFontOfSize:MAX(10, d * (strlen(_control->label) > 2 ? 0.26 : 0.38)) weight:UIFontWeightBold];
    }
}

// Buttons answer a little past their edge (10 pt), so a press that just misses still lands, rather than on
// the camera surface behind.
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)event {
    SPPadKind k = _control->kind;
    if (k == SPPadKindStick || k == SPPadKindTrackpad) return [super pointInside:p withEvent:event];
    return CGRectContainsPoint(CGRectInset(self.bounds, -10, -10), p);
}

// The left stick reaches out to its bands: a touch there goes to the band it's on (pressed on its own).
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)event {
    if (self.hidden || self.alpha < 0.01 || !self.userInteractionEnabled) return nil;
    CGFloat r = self.bounds.size.width / 2;
    if (hypot(p.x - r, p.y - r) <= r) return self;
    if (sp_pad_editing) return nil;
    for (int i = 0; i < 2; i++) {
        if (!_rings[i]) continue;
        CGPoint q = [self convertPoint:p toView:_rings[i]];
        if ([_rings[i] pointInside:q withEvent:event]) return _rings[i];
    }
    return nil;
}

- (BOOL)sp_plain {
    SPPadKind k = _control->kind;
    return k != SPPadKindStick && k != SPPadKindTrackpad && k != SPPadKindSurface && k != SPPadKindEdit;
}

- (void)sp_set_pressed:(BOOL)pressed {
    if (_control->kind == SPPadKindStick || _control->kind == SPPadKindTrackpad) return;
    self.transform = pressed ? CGAffineTransformMakeScale(0.92, 0.92) : CGAffineTransformIdentity;
    if ([self sp_plain])
        self.backgroundColor = pressed ? [_base colorWithAlphaComponent:0.6] : _base;
}

// A stick at v (fractions of its radius, +y down on screen).
- (void)sp_stick:(CGPoint)v {
    if (sp_pad_keys()) {
        if (_control->element != 'L') return;
        BOOL want[4] = {v.y < -0.35, v.x < -0.35, v.y > 0.35, v.x > 0.35};
        for (int i = 0; i < 4; i++) {
            if (want[i] == _dir[i]) continue;
            _dir[i] = want[i];
            sp_pad_key(sp_pad_wasd[i], sp_pad_wasd_chars[i], want[i]);
        }
        return;
    }
    if (!sp_vpad_on) return;
    GCControllerDirectionPad *pad = _control->element == 'L' ? sp_vpad.extendedGamepad.leftThumbstick
                                                              : sp_vpad.extendedGamepad.rightThumbstick;
    [pad setValueForXAxis:v.x yAxis:-v.y];  // GameController's +y is up
}

- (void)sp_button:(BOOL)down {
    if (_control->element == SPGL2 || _control->element == SPGR2) {
        sp_vpad_trigger(_control->element == SPGR2, 0, down);
        return;
    }
    if (sp_pad_keys()) {
        if (_control->mac) sp_pad_key(_control->mac, _control->chars, down);
        return;
    }
    if (sp_vpad_on) [sp_vpad_button(_control->element) setValue:down ? 1 : 0];
}

- (void)sp_release {
    if (_held) {
        _held = NO;
        switch (_control->kind) {
        case SPPadKindButton: [self sp_button:NO]; break;
        case SPPadKindDpad: sp_vpad_dpad(_control->element, NO); break;
        case SPPadKindClick: sp_mouse_button(_control->element, NO, sp_pointer); break;
        case SPPadKindKey: sp_pad_key(_control->mac, _control->chars, NO); break;
        default: break;
        }
    }
    if (_dragging_right) {
        _dragging_right = NO;
        sp_mouse_button(1, NO, sp_pointer);
    }
    if (_control->kind == SPPadKindStick) {
        if (_clicking) {
            _clicking = NO;
            [self sp_stick_click:NO];
        }
        [self sp_stick:CGPointZero];
        if (_rings[0]) [self sp_set_band:0];
        for (int i = 0; i < 2; i++) [_rings[i] sp_release];
    }
    [self sp_set_pressed:NO];
    _touch = _touch2 = nil;
    _two = NO;
    [self setNeedsLayout];
}

// The bands lightly shaded at rest, in their colour while held: RT a cool blue, LT a warm amber.
- (void)sp_paint_bands {
    for (int i = 0; i < 2; i++) {
        if (!_rings[i]) continue;
        int which = i ? 0 : 1;
        BOOL on = sp_trig[which][1] || sp_trig[which][2];
        UIColor *tint = i ? [UIColor colorWithRed:1 green:0.72 blue:0.35 alpha:1] : [UIColor colorWithRed:0.45 green:0.68 blue:1 alpha:1];
        CGFloat rest = i ? 0.045 : 0.07;
        _rings[i].layer.borderColor = [tint colorWithAlphaComponent:on ? 0.32 : rest].CGColor;
        _ring_labels[i].textColor = [tint colorWithAlphaComponent:on ? 0.95 : 0.45];
    }
}

- (void)sp_set_band:(int)band {
    if (band == _band) return;
    if (_band) sp_vpad_trigger(_band == 1, 1, NO);   // band 1 is RT (which 1), band 2 LT (which 0)
    _band = band;
    if (_band) sp_vpad_trigger(_band == 1, 1, YES);
    [self sp_paint_bands];
}

- (void)sp_stick_click:(BOOL)down {
    if (sp_vpad_on && !sp_pad_keys()) [sp_vpad_button(_control->element == 'L' ? SPGL3 : SPGR3) setValue:down ? 1 : 0];
    _knob.backgroundColor = down ? [UIColor colorWithWhite:0.7 alpha:1] : [UIColor colorWithWhite:0.92 alpha:1];
    sp_pad_say([NSString stringWithFormat:@"%s3 %s", _control->element == 'L' ? "L" : "R", down ? "down" : "up"]);
}

- (void)sp_track_stick:(UITouch *)t {
    CGFloat r = self.bounds.size.width / 2;
    CGPoint p = [t locationInView:self];
    CGPoint v = CGPointMake((p.x - r) / r, (p.y - r) / r);
    CGFloat len = hypot(v.x, v.y);
    if (len > 1) v = CGPointMake(v.x / len, v.y / len);
    _knob.center = CGPointMake(r + v.x * r * 0.6, r + v.y * r * 0.6);
    // Past the stick's edge, the stick stays at full tilt and the band under the finger holds its trigger.
    if (_rings[0]) {
        CGFloat band = round((r - _knob.bounds.size.width / 2) * 1.3), out = len * r - r;
        [self sp_set_band:out <= 0 ? 0 : out <= band ? 1 : 2];
    }
    // The left stick runs sooner: full tilt at 60% of the way to its edge, a small dead zone in the middle,
    // the same direction (the knob still follows the finger). The right stick stays linear, for the camera.
    if (_control->element == 'L') {
        CGFloat m = MIN(len, 1), dead = 0.06, full = 0.6;
        CGFloat out_m = m <= dead ? 0 : MIN((m - dead) / (full - dead), 1);
        v = m > 0 ? CGPointMake(v.x / MAX(m, 1e-6) * out_m, v.y / MAX(m, 1e-6) * out_m) : CGPointZero;
    }
    [self sp_stick:v];
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_control->kind == SPPadKindTrackpad && _touch && !_touch2 && !sp_pad_editing) {
        _touch2 = touches.anyObject;
        _two = YES;
        return;
    }
    if (_touch) return;
    _touch = touches.anyObject;
    CGPoint p = [_touch locationInView:self.superview];
    if (sp_pad_editing && _control->kind != SPPadKindEdit && _control->kind != SPPadKindSurface) {
        _grab = CGPointMake(p.x - self.center.x, p.y - self.center.y);
        self.alpha = 0.7;
        return;
    }
    switch (_control->kind) {
    case SPPadKindButton:
        _held = YES;
        [self sp_set_pressed:YES];
        [self sp_button:YES];
        break;
    case SPPadKindDpad:
        _held = YES;
        [self sp_set_pressed:YES];
        sp_vpad_dpad(_control->element, YES);
        break;
    case SPPadKindClick:
        _held = YES;
        [self sp_set_pressed:YES];
        sp_pad_pointer(YES);
        sp_mouse_button(_control->element, YES, sp_pointer);
        break;
    case SPPadKindKey:
        _held = YES;
        [self sp_set_pressed:YES];
        sp_pad_key(_control->mac, _control->chars, YES);
        break;
    case SPPadKindStick: {
        // A double tap on the knob, the second held, is the stick's click (L3, R3).
        CGFloat r = self.bounds.size.width / 2;
        CGPoint q = [_touch locationInView:self];
        _on_knob = hypot(q.x - r, q.y - r) <= _knob.bounds.size.width / 2 + 6;
        _start = q;
        _began = event.timestamp;
        _moved = NO;
        if (_on_knob && _tap_at && event.timestamp - _tap_at < 0.35) {
            _clicking = YES;
            _tap_at = 0;
            [self sp_stick_click:YES];
        }
        [self sp_track_stick:_touch];
        break;
    }
    case SPPadKindTrackpad:
        sp_pad_pointer(YES);
        _last = _start = [_touch locationInView:self];
        _began = event.timestamp;
        _moved = NO;
        break;
    default:
        [self sp_set_pressed:YES];
        break;
    }
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!_touch || ![touches containsObject:_touch]) return;
    if (sp_pad_editing && _control->kind != SPPadKindEdit && _control->kind != SPPadKindSurface) {
        CGPoint p = [_touch locationInView:self.superview];
        CGSize in = self.superview.bounds.size, s = self.bounds.size;
        self.center = CGPointMake(MIN(MAX(p.x - _grab.x, s.width / 2), in.width - s.width / 2),
                                  MIN(MAX(p.y - _grab.y, s.height / 2), in.height - s.height / 2));
        return;
    }
    if (_control->kind == SPPadKindStick) {
        CGPoint q = [_touch locationInView:self];
        if (hypot(q.x - _start.x, q.y - _start.y) > 10) _moved = YES;
        [self sp_track_stick:_touch];
    } else if (_control->kind == SPPadKindTrackpad) {
        CGPoint p = [_touch locationInView:self];
        if (hypot(p.x - _start.x, p.y - _start.y) > 6) _moved = YES;
        // Two fingers moving: the right button held, as a right-drag turns the camera.
        if (_two && _moved && !_dragging_right) {
            _dragging_right = YES;
            sp_mouse_button(1, YES, sp_pointer);
        }
        sp_pad_mouse_by(p.x - _last.x, p.y - _last.y);
        _last = p;
    }
}

- (void)sp_touch_done:(NSSet<UITouch *> *)touches inside:(BOOL)inside event:(UIEvent *)event {
    if (_touch2 && [touches containsObject:_touch2] && ![touches containsObject:_touch]) {
        _touch2 = nil;  // the second finger lifted first: the gesture stays two-fingered
        return;
    }
    if (!_touch || ![touches containsObject:_touch]) return;
    SPPadKind kind = _control->kind;
    if (sp_pad_editing && kind != SPPadKindEdit && kind != SPPadKindSurface) {
        self.alpha = 1;
        _touch = nil;
        [sp_pad sp_moved:self];
        return;
    }
    if (kind == SPPadKindStick && !_clicking)
        _tap_at = _on_knob && !_moved && event.timestamp - _began < 0.25 ? event.timestamp : 0;
    if (kind == SPPadKindTrackpad && !_moved && inside && event.timestamp - _began < 0.35) {
        NSInteger button = _two ? 1 : 0;  // a tap clicks; two fingers, a right click
        sp_mouse_button(button, YES, sp_pointer);
        sp_mouse_button(button, NO, sp_pointer);
    }
    [self sp_release];
    if (!inside) return;
    if (kind == SPPadKindEdit) [sp_pad sp_toggle_edit];
    if (kind == SPPadKindSurface) [sp_pad sp_toggle_surface];
    if (kind == SPPadKindKeyboard) {
        CGRect g = sp_game_rect();
        sp_keyboard_menu(CGPointMake(CGRectGetMidX(g), CGRectGetMidY(g)));
    }
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    BOOL inside = CGRectContainsPoint(self.bounds, [_touch ?: touches.anyObject locationInView:self]);
    [self sp_touch_done:touches inside:inside event:event];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self sp_touch_done:touches inside:NO event:event];
}
@end

// ---- the controller

@implementation SPPadView {
    NSMutableArray<SPPadControlView *> *_views;
    UIView *_bar;
    UISegmentedControl *_presets, *_button_presets, *_camera, *_upright, *_landscape;  // _presets: the sticks'

    CGSize _laid;
    UITouch *_look;        // the camera surface's finger
    CGPoint _look_origin;  // where its floating stick is centred
    UIView *_look_ring;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.multipleTouchEnabled = YES;
    CAGradientLayer *g = [NSClassFromString(@"CAGradientLayer") layer];  // QuartzCore isn't linked directly
    g.colors = @[(id)[UIColor colorWithRed:0.16 green:0.15 blue:0.20 alpha:1].CGColor,
                 (id)[UIColor colorWithRed:0.08 green:0.08 blue:0.10 alpha:1].CGColor];
    g.name = @"sp_pad_background";
    [self.layer insertSublayer:g atIndex:0];
    _views = [NSMutableArray array];
    for (size_t i = 0; i < sp_pad_count; i++) {
        SPPadControlView *v = [[SPPadControlView alloc] initWithControl:&sp_pad_controls[i]];
        [_views addObject:v];
        [self addSubview:v];
    }
    [self sp_make_bar];
    [self sp_show_surface];
    return self;
}

// Per screen, and per orientation: landscape's moves and presets are its own.
- (NSString *)sp_screen_key {
    CGSize s = sp_window.windowScene.screen.bounds.size;
    return [NSString stringWithFormat:@"%gx%g%@", MIN(s.width, s.height), MAX(s.width, s.height), sp_pad_overlay ? @"_land" : @""];
}

// part: @"sticks" or @"buttons".
- (NSString *)sp_layout_key:(NSString *)part {
    return [NSString stringWithFormat:@"sp_pad_layout_%@_%@", part, [self sp_screen_key]];
}

- (SPPadLayout)sp_layout:(NSString *)part {
    id v = [NSUserDefaults.standardUserDefaults objectForKey:[self sp_layout_key:part]];
    if (!v) return [part isEqualToString:@"sticks"] ? SPPadLayoutWide : SPPadLayoutCompact;
    return (SPPadLayout)MIN(MAX([v integerValue], 0), 2);
}

- (NSMutableDictionary *)sp_moves {
    NSDictionary *d = [NSUserDefaults.standardUserDefaults dictionaryForKey:[@"sp_pad_pos_" stringByAppendingString:[self sp_screen_key]]];
    return d ? [d mutableCopy] : [NSMutableDictionary dictionary];
}

- (void)sp_save_moves:(NSDictionary *)moves {
    NSString *key = [@"sp_pad_pos_" stringByAppendingString:[self sp_screen_key]];
    if (moves.count) [NSUserDefaults.standardUserDefaults setObject:moves forKey:key];
    else [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
}

// The presets' sizes follow the controller's room (an iPhone Duo's inner screen gives it more than its
// outer): its height over 360 pt or its width over 420, between 0.7 and 1.3.
- (CGFloat)sp_unit {
    CGSize s = self.bounds.size;
    if (sp_pad_overlay) return MIN(MAX(MIN(s.height / 520, s.width / 900), 0.6), 1.1);  // over the game: smaller
    return MIN(MAX(MIN(s.height / 360, s.width / 420), 0.7), 1.3);
}

- (void)sp_layout_controls {
    CGSize s = self.bounds.size;
    if (s.width <= 0 || s.height <= 0) return;
    CGFloat button, spacing, stick, stick_spacing, unit = [self sp_unit];
    sp_pad_metrics([self sp_layout:@"buttons"], &button, &spacing);
    sp_pad_metrics([self sp_layout:@"sticks"], &stick, &stick_spacing);
    button *= unit;
    spacing *= unit;
    stick *= unit;
    NSDictionary *moves = [self sp_moves];
    for (SPPadControlView *v in _views) {
        const SPPadControl *c = v.control;
        CGFloat button_ = button;
        if (c->kind == SPPadKindStick) button = stick;
        CGSize size = c->kind == SPPadKindTrackpad ? CGSizeMake(round(s.width * c->size), round(s.height * c->size_h))
                                                   : CGSizeMake(round(button * c->size), round(button * c->size));
        CGFloat ax = sp_pad_overlay ? c->lax : c->ax, ay = sp_pad_overlay ? c->lay : c->ay;
        CGPoint p = CGPointMake(ax * s.width + c->dx * spacing, ay * s.height + c->dy * spacing);
        NSArray *moved = moves[@(c->ident)];
        if ([moved isKindOfClass:NSArray.class] && moved.count == 2)
            p = CGPointMake([moved[0] doubleValue] * s.width, [moved[1] doubleValue] * s.height);
        p.x = MIN(MAX(p.x, size.width / 2), s.width - size.width / 2);
        p.y = MIN(MAX(p.y, size.height / 2), s.height - size.height / 2);
        v.bounds = (CGRect){CGPointZero, size};
        v.center = p;
        [v setNeedsLayout];
        button = button_;
    }
    _laid = s;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    for (CALayer *l in self.layer.sublayers)
        if ([l.name isEqualToString:@"sp_pad_background"]) l.frame = self.bounds;
    if (!CGSizeEqualToSize(_laid, self.bounds.size)) [self sp_layout_controls];
    CGFloat w = MIN(self.bounds.size.width - 24, 440);
    _bar.frame = CGRectMake((self.bounds.size.width - w) / 2, 8, w, 198);
    [self sp_layout_bar];
}

// ---- surfaces

- (void)sp_show_surface {
    SPPadSurface surface = sp_pad_surface();
    int bit = surface == SPPadSurfaceController ? SPSurfC : SPSurfK;
    for (SPPadControlView *v in _views) {
        BOOL show = (v.control->surfaces & bit) != 0;
        if (v.control->kind == SPPadKindStick && v.control->element == 'R') show = show && !sp_pad_camera_surface();
        if (sp_pad_overlay && v.control->lax < 0) show = NO;
        // Landscape with the controls off: only the controller's ⚙, to turn them on again.
        if (sp_pad_overlay && !sp_pad_landscape_on()) show = v.control->kind == SPPadKindEdit && v.control->surfaces == SPSurfC;
        if (!show) [v sp_release];
        v.hidden = !show;
        [v sp_refresh_icon];
    }
    [self sp_look_end];
    BOOL showing = !self.hidden && self.window;
    BOOL live = showing && !(sp_pad_overlay && !sp_pad_landscape_on());
    sp_vpad_set(live && surface == SPPadSurfaceController);
    // Over the game, the game itself is the trackpad (its own touches): no pointer of ours.
    sp_pad_pointer(live && !sp_pad_overlay && surface == SPPadSurfaceKeyboardTrackpad);
}

- (void)sp_toggle_surface {
    SPPadSurface next = sp_pad_surface() == SPPadSurfaceController ? SPPadSurfaceKeyboardTrackpad : SPPadSurfaceController;
    [NSUserDefaults.standardUserDefaults setInteger:next forKey:@"sp_pad_surface"];
    sp_pad_say(next == SPPadSurfaceController ? @"surface: controller" : @"surface: keyboard and trackpad");
    [self sp_show_surface];
}

// Over the game, the controller's empty space is the game's: only a control takes a touch.
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:p withEvent:event];
    return sp_pad_overlay && hit == self ? nil : hit;
}

- (void)sp_set_overlay:(BOOL)overlay {
    sp_pad_overlay = overlay;
    for (CALayer *l in self.layer.sublayers)
        if ([l.name isEqualToString:@"sp_pad_background"]) l.hidden = overlay;
    for (SPPadControlView *v in _views) v.alpha = overlay && v.control->kind != SPPadKindStick ? 0.62 : 1;
    if (sp_pad_editing) [self sp_toggle_edit];
    _laid = CGSizeZero;
    [self setNeedsLayout];
    [self sp_show_surface];
}

// ---- the camera surface: the background as a floating right stick

- (CGFloat)sp_look_radius {
    return round(52 * [self sp_unit]);
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_look || sp_pad_editing || sp_pad_overlay || !sp_pad_camera_surface() || sp_pad_surface() != SPPadSurfaceController) return;
    _look = touches.anyObject;
    _look_origin = [_look locationInView:self];
    if (!_look_ring) {
        _look_ring = [[UIView alloc] init];
        _look_ring.userInteractionEnabled = NO;
        _look_ring.backgroundColor = [UIColor colorWithWhite:1 alpha:0.06];
        _look_ring.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.22].CGColor;
        _look_ring.layer.borderWidth = 1.5;
        [self insertSubview:_look_ring atIndex:0];
    }
    CGFloat r = [self sp_look_radius];
    _look_ring.bounds = CGRectMake(0, 0, r * 2, r * 2);
    _look_ring.layer.cornerRadius = r;
    _look_ring.center = _look_origin;
    _look_ring.hidden = NO;
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!_look || ![touches containsObject:_look]) return;
    CGPoint p = [_look locationInView:self];
    CGFloat r = [self sp_look_radius];
    CGFloat dx = p.x - _look_origin.x, dy = p.y - _look_origin.y, len = hypot(dx, dy);
    // Past its reach, the stick's centre follows the finger, so one sweep keeps turning.
    if (len > r) {
        _look_origin = CGPointMake(p.x - dx / len * r, p.y - dy / len * r);
        _look_ring.center = _look_origin;
        dx = dx / len * r;
        dy = dy / len * r;
    }
    if (sp_vpad_on) [sp_vpad.extendedGamepad.rightThumbstick setValueForXAxis:dx / r yAxis:-dy / r];
}

- (void)sp_look_end {
    if (!_look) return;
    _look = nil;
    _look_ring.hidden = YES;
    if (sp_vpad_on) [sp_vpad.extendedGamepad.rightThumbstick setValueForXAxis:0 yAxis:0];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_look && [touches containsObject:_look]) [self sp_look_end];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_look && [touches containsObject:_look]) [self sp_look_end];
}

// ---- Edit mode

- (void)sp_make_bar {
    _bar = [[UIView alloc] init];
    _bar.backgroundColor = [UIColor colorWithWhite:0 alpha:0.85];
    _bar.layer.cornerRadius = 14;
    _bar.hidden = YES;
    _presets = [[UISegmentedControl alloc] initWithItems:@[@"Compact", @"Standard", @"Wide"]];
    [_presets addTarget:self action:@selector(sp_preset:) forControlEvents:UIControlEventValueChanged];
    [_bar addSubview:_presets];
    _button_presets = [[UISegmentedControl alloc] initWithItems:@[@"Compact", @"Standard", @"Wide"]];
    [_button_presets addTarget:self action:@selector(sp_preset:) forControlEvents:UIControlEventValueChanged];
    [_bar addSubview:_button_presets];
    NSArray *names = @[@"Sticks", @"Buttons"];
    for (NSUInteger i = 0; i < 2; i++) {
        UILabel *l = [[UILabel alloc] init];
        l.text = names[i];
        l.textColor = [UIColor colorWithWhite:1 alpha:0.8];
        l.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        l.tag = 10 + i;
        [_bar addSubview:l];
    }
    _camera = [[UISegmentedControl alloc] initWithItems:@[@"Camera: right stick", @"Camera: whole pad"]];
    [_camera addTarget:self action:@selector(sp_camera:) forControlEvents:UIControlEventValueChanged];
    [_bar addSubview:_camera];
    _upright = [[UISegmentedControl alloc] initWithItems:@[@"Upright: on", @"Upright: off"]];
    [_upright addTarget:self action:@selector(sp_upright:) forControlEvents:UIControlEventValueChanged];
    [_bar addSubview:_upright];
    _landscape = [[UISegmentedControl alloc] initWithItems:@[@"Landscape: on", @"Landscape: off"]];
    [_landscape addTarget:self action:@selector(sp_landscape:) forControlEvents:UIControlEventValueChanged];
    [_bar addSubview:_landscape];
    NSArray *titles = @[@"Reset", @"", @"Done"];
    SEL actions[3] = {@selector(sp_reset), @selector(sp_reset), @selector(sp_toggle_edit)};
    for (NSUInteger i = 0; i < 3; i++) {
        if (i == 1) continue;
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        [b setTitle:titles[i] forState:UIControlStateNormal];
        if (i == 2) b.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
        [b addTarget:self action:actions[i] forControlEvents:UIControlEventTouchUpInside];
        b.tag = i + 1;
        [_bar addSubview:b];
    }
    UILabel *hint = [[UILabel alloc] init];
    hint.text = @"Drag buttons to move them";
    hint.textColor = [UIColor colorWithWhite:1 alpha:0.7];
    hint.font = [UIFont systemFontOfSize:12];
    hint.textAlignment = NSTextAlignmentCenter;
    hint.tag = 4;
    [_bar addSubview:hint];
    [self addSubview:_bar];
}

- (void)sp_layout_bar {
    CGFloat w = _bar.bounds.size.width;
    [_bar viewWithTag:10].frame = CGRectMake(12, 8, 64, 32);
    [_bar viewWithTag:11].frame = CGRectMake(12, 46, 64, 32);
    _presets.frame = CGRectMake(78, 8, w - 88, 32);
    _button_presets.frame = CGRectMake(78, 46, w - 88, 32);
    _camera.frame = CGRectMake(10, 84, w - 20, 32);
    _upright.frame = CGRectMake(10, 122, (w - 26) / 2, 32);
    _landscape.frame = CGRectMake(16 + (w - 26) / 2, 122, (w - 26) / 2, 32);
    [_bar viewWithTag:1].frame = CGRectMake(10, 160, 56, 30);
    [_bar viewWithTag:3].frame = CGRectMake(w - 66, 160, 56, 30);
    UIView *hint = [_bar viewWithTag:4];
    hint.frame = CGRectMake(70, 160, MAX(0, w - 140), 30);
    hint.hidden = hint.frame.size.width < 90;
}

- (void)sp_toggle_edit {
    sp_pad_editing = !sp_pad_editing;
    [self sp_release_all];
    _presets.selectedSegmentIndex = [self sp_layout:@"sticks"];
    _button_presets.selectedSegmentIndex = [self sp_layout:@"buttons"];
    _camera.selectedSegmentIndex = sp_pad_camera_surface() ? 1 : 0;
    _upright.selectedSegmentIndex = sp_control_portrait_allowed() ? 0 : 1;
    _landscape.selectedSegmentIndex = sp_pad_landscape_on() ? 0 : 1;
    _bar.hidden = !sp_pad_editing;
    [self bringSubviewToFront:_bar];
    for (SPPadControlView *v in _views) {
        SPPadKind k = v.control->kind;
        if (k == SPPadKindStick || k == SPPadKindTrackpad || k == SPPadKindEdit || k == SPPadKindSurface) continue;
        v.layer.borderColor = [UIColor colorWithRed:0.45 green:0.6 blue:1 alpha:1].CGColor;
        v.layer.borderWidth = sp_pad_editing ? 2 : 0;
    }
    sp_pad_say(sp_pad_editing ? @"edit mode on" : @"edit mode off");
}

- (void)sp_preset:(UISegmentedControl *)s {
    NSString *part = s == _presets ? @"sticks" : @"buttons";
    [NSUserDefaults.standardUserDefaults setInteger:s.selectedSegmentIndex forKey:[self sp_layout_key:part]];
    sp_pad_say([NSString stringWithFormat:@"%@ %@ on %@", part, [s titleForSegmentAtIndex:s.selectedSegmentIndex], [self sp_screen_key]]);
    [UIView animateWithDuration:0.2 animations:^{ [self sp_layout_controls]; }];
}

- (void)sp_camera:(UISegmentedControl *)s {
    [NSUserDefaults.standardUserDefaults setObject:s.selectedSegmentIndex == 1 ? @"surface" : @"stick" forKey:@"sp_pad_camera"];
    sp_pad_say(s.selectedSegmentIndex == 1 ? @"camera: whole pad" : @"camera: right stick");
    [self sp_show_surface];
}

- (void)sp_reset {
    [self sp_save_moves:@{}];
    sp_pad_say([@"moves forgotten on " stringByAppendingString:[self sp_screen_key]]);
    [UIView animateWithDuration:0.2 animations:^{ [self sp_layout_controls]; }];
}

// Upright off: the app stays landscape, as before control modes; on: it may turn upright again.
- (void)sp_upright:(UISegmentedControl *)seg {
    BOOL on = seg.selectedSegmentIndex == 0;
    [NSUserDefaults.standardUserDefaults setObject:on ? @"auto" : @"direct" forKey:@"sp_control_mode"];
    sp_pad_say(on ? @"upright controls on" : @"upright controls off (landscape only)");
    [sp_window.rootViewController setNeedsUpdateOfSupportedInterfaceOrientations];
    if (on) return;
    if (sp_pad_editing) [self sp_toggle_edit];
    UIWindowSceneGeometryPreferencesIOS *prefs =
        [[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:UIInterfaceOrientationMaskLandscape];
    [sp_window.windowScene requestGeometryUpdateWithPreferences:prefs errorHandler:^(NSError *e) {
        sp_pad_say([@"landscape request refused: " stringByAppendingString:e.localizedDescription ?: @"?"]);
    }];
}

- (void)sp_landscape:(UISegmentedControl *)seg {
    BOOL on = seg.selectedSegmentIndex == 0;
    [NSUserDefaults.standardUserDefaults setObject:on ? @"on" : @"off" forKey:@"sp_pad_landscape"];
    sp_pad_say(on ? @"landscape controls on" : @"landscape controls off");
    [self sp_show_surface];
}

- (void)sp_moved:(SPPadControlView *)v {
    CGSize s = self.bounds.size;
    if (s.width <= 0 || s.height <= 0) return;
    NSMutableDictionary *moves = [self sp_moves];
    moves[@(v.control->ident)] = @[@(v.center.x / s.width), @(v.center.y / s.height)];
    [self sp_save_moves:moves];
}

- (void)sp_release_all {
    for (SPPadControlView *v in _views) [v sp_release];
}
@end

// ---- following the mode

// From sp_window_track_scene, every pump: the controller shows under the game in SPControlModeOnScreen and
// hides otherwise (releasing what it held, the virtual pad disconnected), sized to sp_controls_rect.
static void sp_controls_update(void) {
    if (!sp_window) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // The hinge: whether this is an iPhone Duo at all (spwindow.m's sp_is_duo), and tabletop (sp_tabletop):
        // partially open is tabletop when the scene is landscape. A phone without a hinge never reports one.
        if (@available(iOS 27.1, *)) {
            UIHingeInteraction *hinge = [[UIHingeInteraction alloc] initWithUpdateHandler:^(UIHingeInteraction *i, UIHingeInteractionUpdate *u) {
                if (!u.hinge) return;
                if (!sp_is_duo()) {
                    sp_duo = 1;
                    [NSUserDefaults.standardUserDefaults setBool:YES forKey:@"sp_duo"];
                    sp_pad_say(@"hinge seen: an iPhone Duo, control modes on");
                    [sp_window.rootViewController setNeedsUpdateOfSupportedInterfaceOrientations];
                }
                BOOL partial = u.hinge.status == UIHingeStatusPartiallyOpen;
                if (partial != sp_tabletop)
                    sp_pad_say([NSString stringWithFormat:@"hinge partly open at %.0f°: %@", u.hinge.angle * 180 / M_PI,
                                partial ? @"tabletop" : @"not tabletop"]);
                sp_tabletop = partial;
            }];
            [sp_window addInteraction:hinge];
        }
    });
    CGRect r = sp_controls_rect();
    BOOL show = r.size.width > 0 && r.size.height > 60;
    if (!sp_pad) {
        if (!show) return;
        sp_pad = [[SPPadView alloc] initWithFrame:r];
        sp_pad.layer.zPosition = 3000;  // over the hover layer and the cursor (spevent.m)
        sp_pad.hidden = YES;
        [sp_window addSubview:sp_pad];
    }
    if (sp_pad.hidden == !show && (!show || CGRectEqualToRect(sp_pad.frame, r)) &&
        (!show || sp_pad_overlay == (sp_control_mode() == SPControlModeOverlay))) return;
    if (!show) {
        if (sp_pad_editing) [sp_pad sp_toggle_edit];
        [sp_pad sp_release_all];
        sp_pad.hidden = YES;
        [sp_pad sp_show_surface];
        sp_pad_say(@"off (direct)");
        return;
    }
    BOOL was_hidden = sp_pad.hidden;
    BOOL overlay = sp_control_mode() == SPControlModeOverlay;
    if (overlay != sp_pad_overlay) {
        sp_pad.frame = r;
        [sp_pad sp_set_overlay:overlay];
        sp_pad_say(overlay ? @"over the game (landscape)" : @"under the game (upright)");
    }
    sp_pad.frame = r;
    sp_pad.hidden = NO;
    [sp_window bringSubviewToFront:sp_pad];
    if (was_hidden) {
        sp_pad_say([NSString stringWithFormat:@"on, %gx%g pt under the game", r.size.width, r.size.height]);
        [sp_pad sp_show_surface];
    }
}

#else
static void sp_controls_update(void) {}
#endif
