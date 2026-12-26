#import <UIKit/UIKit.h>
#import <SafariServices/SafariServices.h>

// Remplace par l'adresse de ta page (https obligatoire)
#define PAGE_EN_LIGNE @"https://www.wikipedia.org"

#define STORE [NSUserDefaults standardUserDefaults]

static NSString *const kCourses = @"HamidSavedCourses";

// Texte modifiable (ou texte par défaut)
static NSString *Txt(NSString *key, NSString *def) {
    NSString *v = [STORE stringForKey:key];
    return v.length ? v : def;
}

static NSMutableArray *LoadCourses(void) {
    NSArray *saved = [STORE arrayForKey:kCourses];
    if (saved) return [saved mutableCopy];
    return [@[
        @{@"subject": @"Philosophie", @"subtitle": @"La conscience", @"icon": @"🧠",
          @"content": @"La conscience est la connaissance qu'a le sujet de lui-même et du monde.\n\nDescartes : « Je pense, donc je suis. »\n\nFreud : le Ça, le Moi et le Surmoi."},
        @{@"subject": @"Français", @"subtitle": @"La Négritude", @"icon": @"📖",
          @"content": @"Mouvement né dans les années 1930 (Césaire, Senghor, Damas) pour valoriser l'identité et la culture noires."},
        @{@"subject": @"Histoire-Géo", @"subtitle": @"2e Guerre mondiale et Tchad", @"icon": @"🏛️",
          @"content": @"En août 1940, sous l'impulsion de Félix Éboué, le Tchad se rallie à la France Libre."}
    ] mutableCopy];
}

static void SaveCourses(NSArray *courses) {
    [STORE setObject:courses forKey:kCourses];
}

#pragma mark - Ajouter / modifier un cours

@interface EditorVC : UIViewController
@property (nonatomic) NSInteger index; // -1 = nouveau cours
@end

@implementation EditorVC {
    UITextField *_subject, *_subtitle, *_icon;
    UITextView *_content;
}

- (UITextField *)field:(NSString *)placeholder {
    UITextField *f = [UITextField new];
    f.placeholder = placeholder;
    f.borderStyle = UITextBorderStyleRoundedRect;
    [f.heightAnchor constraintEqualToConstant:44].active = YES;
    return f;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.index < 0 ? @"Nouveau cours" : @"Modifier";
    self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Enregistrer" style:UIBarButtonItemStyleDone target:self action:@selector(save)];

    _subject = [self field:@"Matière"];
    _subtitle = [self field:@"Titre du chapitre"];
    _icon = [self field:@"Emoji (ex : 📚)"];
    _content = [UITextView new];
    _content.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    _content.layer.cornerRadius = 10;

    if (self.index >= 0) {
        NSDictionary *c = LoadCourses()[self.index];
        _subject.text = c[@"subject"];
        _subtitle.text = c[@"subtitle"];
        _icon.text = c[@"icon"];
        _content.text = c[@"content"];
    }

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[_subject, _subtitle, _icon, _content]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];
    UILayoutGuide *g = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:g.topAnchor constant:16],
        [stack.leadingAnchor constraintEqualToAnchor:g.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:g.trailingAnchor constant:-16],
        [stack.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor constant:-12]
    ]];
}

- (void)save {
    if (!_subject.text.length || !_content.text.length) {
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Cours incomplet" message:@"Écris la matière et le texte du cours." preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:a animated:YES completion:nil];
        return;
    }
    NSMutableArray *all = LoadCourses();
    NSMutableDictionary *c = self.index < 0 ? [NSMutableDictionary new] : [all[self.index] mutableCopy];
    c[@"subject"] = _subject.text;
    c[@"subtitle"] = _subtitle.text ?: @"";
    c[@"icon"] = _icon.text.length ? _icon.text : @"📚";
    c[@"content"] = _content.text;
    if (self.index < 0) [all addObject:c]; else all[self.index] = c;
    SaveCourses(all);
    [self.navigationController popViewControllerAnimated:YES];
}
@end

#pragma mark - Lire un cours

@interface ReaderVC : UIViewController
@property (nonatomic) NSInteger index;
@end

@implementation ReaderVC {
    UITextView *_text;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _text = [[UITextView alloc] initWithFrame:self.view.bounds];
    _text.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _text.editable = NO;
    _text.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    _text.textContainerInset = UIEdgeInsetsMake(20, 16, 20, 16);
    [self.view addSubview:_text];
    self.navigationItem.rightBarButtonItems = @[
        [[UIBarButtonItem alloc] initWithTitle:@"Modifier" style:UIBarButtonItemStylePlain target:self action:@selector(edit)],
        [[UIBarButtonItem alloc] initWithTitle:@"Terminé ✅" style:UIBarButtonItemStyleDone target:self action:@selector(finish)]
    ];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    NSDictionary *c = LoadCourses()[self.index];
    self.title = c[@"subject"];
    _text.text = c[@"content"];
}

- (void)edit {
    EditorVC *e = [EditorVC new];
    e.index = self.index;
    [self.navigationController pushViewController:e animated:YES];
}

- (void)finish {
    NSMutableArray *all = LoadCourses();
    NSMutableDictionary *c = [all[self.index] mutableCopy];
    if (![c[@"done"] boolValue]) { // +10 points une seule fois
        c[@"done"] = @YES;
        all[self.index] = c;
        SaveCourses(all);
        [STORE setInteger:[STORE integerForKey:@"HamidTotalPoints"] + 10 forKey:@"HamidTotalPoints"];
    }
    [self.navigationController popViewControllerAnimated:YES];
}
@end

#pragma mark - Accueil

@interface HomeVC : UITableViewController
@end

@implementation HomeVC {
    NSMutableArray *_courses;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationController.navigationBar.prefersLargeTitles = YES;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(add)];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.navigationItem.title = Txt(@"name", @"HAMID SALAH 👑");
    _courses = LoadCourses();
    [self.tableView reloadData];
}

- (void)add {
    EditorVC *e = [EditorVC new];
    e.index = -1;
    [self.navigationController pushViewController:e animated:YES];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return s == 0 ? _courses.count : 3;
}

- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    if (s == 1) return @"S'entraîner";
    return [NSString stringWithFormat:@"%@\nMes matières — ⭐ %ld points", Txt(@"goal", @"🔥 Objectif : réussir le BAC A4 !"), (long)[STORE integerForKey:@"HamidTotalPoints"]];
}

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    if (p.section == 0) {
        NSDictionary *c = _courses[p.row];
        cell.textLabel.text = [NSString stringWithFormat:@"%@  %@%@", c[@"icon"], c[@"subject"], [c[@"done"] boolValue] ? @"  ✅" : @""];
        cell.detailTextLabel.text = c[@"subtitle"];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    } else {
        cell.textLabel.text = @[@"🎯  Quiz", @"💬  Conseil du coach", @"🌐  Page en ligne"][p.row];
    }
    return cell;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p {
    [t deselectRowAtIndexPath:p animated:YES];
    if (p.section == 0) {
        ReaderVC *r = [ReaderVC new];
        r.index = p.row;
        [self.navigationController pushViewController:r animated:YES];
    } else if (p.row == 2) {
        SFSafariViewController *web = [[SFSafariViewController alloc] initWithURL:[NSURL URLWithString:PAGE_EN_LIGNE]];
        [self presentViewController:web animated:YES completion:nil];
    } else if (p.row == 0) {
        [self quiz];
    } else {
        [self alert:@"💬 Coach" message:Txt(@"tip", @"Structure ton devoir et cite des auteurs précis.")];
    }
}

- (BOOL)tableView:(UITableView *)t canEditRowAtIndexPath:(NSIndexPath *)p { return p.section == 0; }

- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)p {
    [_courses removeObjectAtIndex:p.row];
    SaveCourses(_courses);
    [t deleteRowsAtIndexPaths:@[p] withRowAnimation:UITableViewRowAnimationAutomatic];
}

- (void)alert:(NSString *)title message:(NSString *)message {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Continuer" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)quiz {
    NSArray *qs = @[
        @[@"En quelle année le Tchad s'est-il rallié à la France Libre ?", @"1940", @"1945", @"1960", @0],
        @[@"Qui a écrit « Je pense, donc je suis » ?", @"Freud", @"Descartes", @"Sartre", @1],
        @[@"Qui est un fondateur de la Négritude ?", @"Aimé Césaire", @"Victor Hugo", @"Albert Camus", @0]
    ];
    NSArray *q = qs[arc4random_uniform((uint32_t)qs.count)];
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"🎯 Quiz" message:q[0] preferredStyle:UIAlertControllerStyleAlert];
    for (NSInteger i = 0; i < 3; i++) {
        [a addAction:[UIAlertAction actionWithTitle:q[i + 1] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
            BOOL win = i == [q[4] integerValue];
            if (win) [STORE setInteger:[STORE integerForKey:@"HamidTotalPoints"] + 5 forKey:@"HamidTotalPoints"];
            [self.tableView reloadData];
            [self alert:win ? @"✅ Bravo !" : @"❌ Raté" message:win ? @"+5 points" : @"Révise et réessaie."];
        }]];
    }
    [a addAction:[UIAlertAction actionWithTitle:@"Fermer" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
@end

#pragma mark - Notes

@interface NotesVC : UIViewController <UITextViewDelegate>
@end

@implementation NotesVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Mes notes";
    UITextView *t = [[UITextView alloc] initWithFrame:self.view.bounds];
    t.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    t.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    t.textContainerInset = UIEdgeInsetsMake(20, 16, 20, 16);
    t.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    t.alwaysBounceVertical = YES;
    t.text = [STORE stringForKey:@"HamidPersonalNotes"];
    t.delegate = self;
    [self.view addSubview:t];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:t action:@selector(resignFirstResponder)];
}
- (void)textViewDidChange:(UITextView *)t {
    [STORE setObject:t.text forKey:@"HamidPersonalNotes"];
}
@end

#pragma mark - Paramètres

@interface SettingsVC : UITableViewController
@end

@implementation SettingsVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Paramètres";
}

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return 5; }

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)p {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.textLabel.text = @[@"Modifier le nom", @"Modifier l'objectif", @"Modifier le conseil", @"Mode sombre", @"Remettre les points à zéro"][p.row];
    if (p.row == 3) {
        UISwitch *s = [UISwitch new];
        s.on = [STORE boolForKey:@"dark"];
        [s addTarget:self action:@selector(dark:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = s;
    }
    if (p.row == 4) cell.textLabel.textColor = UIColor.systemRedColor;
    return cell;
}

- (void)dark:(UISwitch *)s {
    [STORE setBool:s.on forKey:@"dark"];
    self.view.window.overrideUserInterfaceStyle = s.on ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)p {
    [t deselectRowAtIndexPath:p animated:YES];
    if (p.row == 3) return;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:p.row == 4 ? @"Effacer les points ?" : @"Nouveau texte" message:nil preferredStyle:UIAlertControllerStyleAlert];
    NSString *key = p.row < 3 ? @[@"name", @"goal", @"tip"][p.row] : nil;
    if (key) [a addTextFieldWithConfigurationHandler:^(UITextField *f) { f.text = [STORE stringForKey:key]; }];
    [a addAction:[UIAlertAction actionWithTitle:@"Valider" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        if (key) {
            [STORE setObject:a.textFields.firstObject.text forKey:key];
            return;
        }
        [STORE setInteger:0 forKey:@"HamidTotalPoints"];
        NSMutableArray *all = LoadCourses();
        for (NSInteger i = 0; i < all.count; i++) {
            NSMutableDictionary *c = [all[i] mutableCopy];
            [c removeObjectForKey:@"done"];
            all[i] = c;
        }
        SaveCourses(all);
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Annuler" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
@end

#pragma mark - Application (barre en bas)

@interface MainViewController : UITabBarController
@end

#define PROJET @"hamid-chat-a27cb"
#define CLE @"AIzaSyDbJszkCYNWefkyRbckjgyDuB24K_XnKuE"

// Valable tant que la date de fin reçue de Firebase n'est pas passée
static BOOL CodeValide(NSString *code) {
    if (!code.length) return NO;
    NSDate *fin = [STORE objectForKey:[@"fin_" stringByAppendingString:code]];
    return fin && fin.timeIntervalSinceNow > 0;
}

// Lit codes/<code> dans Firestore. Sans Internet, on garde la dernière date connue.
static void VerifierEnLigne(NSString *code, void (^suite)(void)) {
    NSString *id_ = [code stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.alphanumericCharacterSet];
    if (!id_.length) { suite(); return; }
    NSString *url = [NSString stringWithFormat:@"https://firestore.googleapis.com/v1/projects/%@/databases/(default)/documents/codes/%@?key=%@", PROJET, id_, CLE];
    [[NSURLSession.sharedSession dataTaskWithURL:[NSURL URLWithString:url] completionHandler:^(NSData *data, NSURLResponse *r, NSError *e) {
        NSInteger statut = [(NSHTTPURLResponse *)r statusCode];
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *key = [@"fin_" stringByAppendingString:code];
            NSString *diag = e ? @"Pas de connexion Internet." : [NSString stringWithFormat:@"Erreur Firebase %ld.", (long)statut];
            if (statut == 403) diag = @"Erreur 403 : vérifie les Règles Firestore et clique sur Publier.";
            if (statut == 404) diag = @"Erreur 404 : document introuvable (ou base Firestore non créée).";
            if (statut == 404) [STORE removeObjectForKey:key]; // code supprimé
            if (statut == 200 && data) {
                NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
                NSString *texte = json[@"fields"][@"fin"][@"timestampValue"];
                NSISO8601DateFormatter *f = [NSISO8601DateFormatter new];
                NSDate *fin = texte.length >= 19 ? [f dateFromString:[[texte substringToIndex:19] stringByAppendingString:@"Z"]] : nil;
                if (fin) [STORE setObject:fin forKey:key];
                else [STORE removeObjectForKey:key];
                diag = !fin ? @"Champ « fin » absent ou pas de type timestamp." : (fin.timeIntervalSinceNow > 0 ? @"" : @"Ce code est expiré.");
            }
            [STORE setObject:diag forKey:@"diag"];
            suite();
        });
    }] resume];
}

@implementation MainViewController
- (void)verify {
    NSString *code = [STORE stringForKey:@"codeActif"];
    VerifierEnLigne(code ?: @"", ^{ [self checkAccess]; });
}

- (void)checkAccess {
    if (CodeValide([STORE stringForKey:@"codeActif"])) return;
    UIViewController *top = self;
    while (top.presentedViewController) top = top.presentedViewController;
    if ([top.title isEqualToString:@"🔒 Accès"]) return;

    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"🔒 Accès" message:Txt(@"diag", @"Entre ton code.") preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f) {
        f.placeholder = @"Code";
        f.secureTextEntry = YES;
    }];
    [a addAction:[UIAlertAction actionWithTitle:@"Entrer" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        NSString *code = [[a.textFields.firstObject.text lowercaseString] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        [STORE setObject:code forKey:@"codeActif"];
        [self verify];
    }]];
    [top presentViewController:a animated:YES completion:nil];
}

- (UIViewController *)tab:(UIViewController *)vc title:(NSString *)title icon:(NSString *)icon {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.tabBarItem = [[UITabBarItem alloc] initWithTitle:title image:[UIImage systemImageNamed:icon] tag:0];
    return nav;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.tintColor = UIColor.systemOrangeColor;
    // Revérifie au retour dans l'application et chaque minute
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(verify) name:UIApplicationDidBecomeActiveNotification object:nil];
    [NSTimer scheduledTimerWithTimeInterval:60 target:self selector:@selector(verify) userInfo:nil repeats:YES];
    self.viewControllers = @[
        [self tab:[[HomeVC alloc] initWithStyle:UITableViewStyleInsetGrouped] title:@"Accueil" icon:@"house.fill"],
        [self tab:[NotesVC new] title:@"Notes" icon:@"note.text"],
        [self tab:[[SettingsVC alloc] initWithStyle:UITableViewStyleInsetGrouped] title:@"Paramètres" icon:@"gearshape.fill"]
    ];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if ([STORE objectForKey:@"dark"] == nil) [STORE setBool:YES forKey:@"dark"];
    self.view.window.overrideUserInterfaceStyle = [STORE boolForKey:@"dark"] ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight;
    [self verify];
}
@end
