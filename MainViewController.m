#import <UIKit/UIKit.h>

@interface MainViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UIScrollView *mainScroll;
@property (nonatomic, strong) UIScrollView *subjectsScroll;
@property (nonatomic, strong) UILabel *progressTitleLabel;
@property (nonatomic, strong) UILabel *progressPointsLabel;
@property (nonatomic, strong) NSMutableArray *coursesData;
@end

@implementation MainViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.04 green:0.04 blue:0.04 alpha:1.0];
    [self loadDefaultOrSavedCourses];
    [self setupMainUI];
    [self refreshDashboard];
}

- (void)loadDefaultOrSavedCourses {
    NSArray *saved = [[NSUserDefaults standardUserDefaults] arrayForKey:@"HamidSavedCourses"];
    if (saved && saved.count > 0) {
        self.coursesData = [saved mutableCopy];
    } else {
        self.coursesData = [@[
            @{
                @"subject": @"Philosophie",
                @"subtitle": @"6 chapitres",
                @"icon": @"🧠",
                @"color": @"#F59E0B",
                @"content": @"CHAPITRE 1 : LA CONSCIENCE ET L'INCONSCIENT\n\n1. Définition :\nLa conscience est la connaissance immédiate que le sujet a de lui-même, de ses actes et du monde extérieur (Descartes : 'Je pense, donc je suis').\n\n2. L'inconscient psychique :\nSelon Sigmund Freud, le psychisme humain comprend le Ça (pulsions), le Moi (principe de réalité) et le Surmoi (interdits moraux).\n\nCHAPITRE 2 : LA LIBERTÉ ET LE DÉTERMINISME\nLa liberté consiste-t-elle dans l'absence de contraintes ou dans la maîtrise rationnelle de nos actes ?"
            },
            @{
                @"subject": @"Français",
                @"subtitle": @"Mulubé + Négritude",
                @"icon": @"📖",
                @"color": @"#2563EB",
                @"content": @"THÈME 1 : LA NÉGRITUDE\n\nMouvement littéraire et politique né dans les années 1930 (Aimé Césaire, Léopold Sédar Senghor, Léon-Gontran Damas) visant à défendre et valoriser l'identité et la culture noire face à l'assimilation coloniale.\n\nTHÈME 2 : MÉTHODOLOGIE DE LA DISSERTATION\n- Introduction : Amorce, présentation du sujet, problématique, annonce du plan.\n- Développement : 2 ou 3 parties structurées (Thèse, Antithèse, Synthèse) avec connecteurs logiques.\n- Conclusion : Bilan et ouverture."
            },
            @{
                @"subject": @"Histoire-Géo",
                @"subtitle": @"2GM + Tchad",
                @"icon": @"🏛️",
                @"color": @"#10B981",
                @"content": @"HISTOIRE : LA SECONDE GUERRE MONDIALE (1939-1945)\n\n1. Le rôle décisif de l'Afrique et du Tchad :\nDès août 1940, sous l'impulsion de Félix Éboué, le Tchad est le premier territoire à se rallier à la France Libre du Général de Gaulle, servant de base arrière stratégique (colonne Leclerc).\n\nGÉOGRAPHIE : LE TCHAD EN AFRIQUE CENTRALE\nAtouts et défis de l'enclavement, ressources agro-pastorales et pétrolières (bassin de Doba)."
            }
        ] mutableCopy];
        [[NSUserDefaults standardUserDefaults] setObject:self.coursesData forKey:@"HamidSavedCourses"];
    }
}

- (UIColor *)colorFromHex:(NSString *)hex {
    unsigned rgbValue = 0;
    NSScanner *scanner = [NSScanner scannerWithString:hex];
    if ([hex hasPrefix:@"#"]) [scanner setScanLocation:1];
    [scanner scanHexInt:&rgbValue];
    return [UIColor colorWithRed:((rgbValue & 0xFF0000) >> 16)/255.0
                           green:((rgbValue & 0xFF00) >> 8)/255.0
                            blue:(rgbValue & 0xFF)/255.0 alpha:1.0];
}

- (void)setupMainUI {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    
    self.mainScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, w, h)];
    self.mainScroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:self.mainScroll];
    
    CGFloat y = 55;
    
    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, y, w - 100, 28)];
    titleLbl.text = @"HAMID SALAH 👑";
    titleLbl.textColor = [UIColor whiteColor];
    titleLbl.font = [UIFont boldSystemFontOfSize:21];
    [self.mainScroll addSubview:titleLbl];
    
    UILabel *subLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, y + 30, w - 100, 22)];
    subLbl.text = @"Terminale A4 - FINAL";
    subLbl.textColor = [UIColor colorWithWhite:0.75 alpha:1.0];
    subLbl.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    [self.mainScroll addSubview:subLbl];
    
    UIView *crownBadge = [[UIView alloc] initWithFrame:CGRectMake(w - 72, y, 52, 52)];
    crownBadge.backgroundColor = [UIColor colorWithRed:0.98 green:0.75 blue:0.14 alpha:1.0];
    crownBadge.layer.cornerRadius = 26;
    crownBadge.layer.borderWidth = 2.0;
    crownBadge.layer.borderColor = [UIColor colorWithRed:1.0 green:0.45 blue:0.0 alpha:1.0].CGColor;
    [self.mainScroll addSubview:crownBadge];
    
    UILabel *crownEmoji = [[UILabel alloc] initWithFrame:crownBadge.bounds];
    crownEmoji.text = @"👑";
    crownEmoji.textAlignment = NSTextAlignmentCenter;
    crownEmoji.font = [UIFont systemFontOfSize:26];
    [crownBadge addSubview:crownEmoji];
    
    UILongPressGestureRecognizer *secretGesture = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleSecretCrownPress:)];
    secretGesture.minimumPressDuration = 1.8;
    [crownBadge addGestureRecognizer:secretGesture];
    
    y += 72;
    
    UIView *banner = [[UIView alloc] initWithFrame:CGRectMake(20, y, w - 40, 48)];
    banner.backgroundColor = [UIColor colorWithRed:0.96 green:0.45 blue:0.05 alpha:1.0];
    banner.layer.cornerRadius = 14;
    [self.mainScroll addSubview:banner];
    
    UILabel *bannerLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 0, w - 72, 48)];
    bannerLbl.text = @"🔥 Objectif : Réussir le BAC A4 !";
    bannerLbl.textColor = [UIColor whiteColor];
    bannerLbl.font = [UIFont boldSystemFontOfSize:16];
    [banner addSubview:bannerLbl];
    
    y += 66;
    
    UILabel *secLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, y, w - 40, 24)];
    secLbl.text = @"Mes Matières";
    secLbl.textColor = [UIColor whiteColor];
    secLbl.font = [UIFont boldSystemFontOfSize:18];
    [self.mainScroll addSubview:secLbl];
    
    y += 34;
    
    self.subjectsScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, y, w, 195)];
    self.subjectsScroll.showsHorizontalScrollIndicator = NO;
    [self.mainScroll addSubview:self.subjectsScroll];
    
    y += 212;
    
    UIView *progCard = [[UIView alloc] initWithFrame:CGRectMake(20, y, w - 40, 74)];
    progCard.backgroundColor = [UIColor colorWithRed:0.11 green:0.11 blue:0.12 alpha:1.0];
    progCard.layer.cornerRadius = 16;
    progCard.layer.borderWidth = 1.0;
    progCard.layer.borderColor = [UIColor colorWithWhite:0.2 alpha:1.0].CGColor;
    [self.mainScroll addSubview:progCard];
    
    self.progressTitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(18, 12, w - 76, 22)];
    self.progressTitleLabel.textColor = [UIColor whiteColor];
    self.progressTitleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    [progCard addSubview:self.progressTitleLabel];
    
    self.progressPointsLabel = [[UILabel alloc] initWithFrame:CGRectMake(18, 38, w - 76, 22)];
    self.progressPointsLabel.textColor = [UIColor colorWithRed:0.98 green:0.80 blue:0.20 alpha:1.0];
    self.progressPointsLabel.font = [UIFont boldSystemFontOfSize:15];
    [progCard addSubview:self.progressPointsLabel];
    
    y += 92;
    
    [self addMainButtonWithTitle:@"🎯 QUIZ" colorHex:@"#F97316" y:y tag:1];
    y += 64;
    [self addMainButtonWithTitle:@"📝 NOTES" colorHex:@"#7C3AED" y:y tag:2];
    y += 64;
    [self addMainButtonWithTitle:@"💬 CHAT HAMID" colorHex:@"#059669" y:y tag:3];
    y += 80;
    
    self.mainScroll.contentSize = CGSizeMake(w, y);
}

- (void)addMainButtonWithTitle:(NSString *)title colorHex:(NSString *)hex y:(CGFloat)y tag:(NSInteger)tag {
    CGFloat w = self.view.bounds.size.width;
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(20, y, w - 40, 52);
    btn.backgroundColor = [self colorFromHex:hex];
    btn.layer.cornerRadius = 14;
    [btn setTitle:title forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    btn.tag = tag;
    [btn addTarget:self action:@selector(mainButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.mainScroll addSubview:btn];
}


- (void)refreshDashboard {
    for (UIView *v in self.subjectsScroll.subviews) {
        [v removeFromSuperview];
    }
    
    CGFloat x = 20;
    for (NSInteger i = 0; i < self.coursesData.count; i++) {
        NSDictionary *item = self.coursesData[i];
        UIView *card = [[UIView alloc] initWithFrame:CGRectMake(x, 0, 165, 190)];
        card.backgroundColor = [self colorFromHex:item[@"color"]];
        card.layer.cornerRadius = 18;
        [self.subjectsScroll addSubview:card];
        
        UILabel *iconLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 16, 44, 44)];
        iconLbl.text = item[@"icon"];
        iconLbl.font = [UIFont systemFontOfSize:34];
        [card addSubview:iconLbl];
        
        UILabel *subTitle = [[UILabel alloc] initWithFrame:CGRectMake(16, 72, 135, 24)];
        subTitle.text = item[@"subject"];
        subTitle.textColor = [UIColor whiteColor];
        subTitle.font = [UIFont boldSystemFontOfSize:17];
        [card addSubview:subTitle];
        
        UILabel *descLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 98, 135, 20)];
        descLbl.text = item[@"subtitle"];
        descLbl.textColor = [UIColor colorWithWhite:0.95 alpha:0.9];
        descLbl.font = [UIFont systemFontOfSize:13];
        [card addSubview:descLbl];
        
        UIButton *readBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        readBtn.frame = CGRectMake(16, 136, 133, 38);
        readBtn.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
        readBtn.layer.cornerRadius = 10;
        readBtn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        readBtn.contentEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 0);
        [readBtn setTitle:@"Lire ›" forState:UIControlStateNormal];
        [readBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        readBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
        readBtn.tag = i;
        [readBtn addTarget:self action:@selector(openCourseReader:) forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:readBtn];
        
        x += 179;
    }
    self.subjectsScroll.contentSize = CGSizeMake(x + 10, 195);
    
    NSInteger finishedCount = [[NSUserDefaults standardUserDefaults] integerForKey:@"HamidFinishedCount"];
    NSInteger points = [[NSUserDefaults standardUserDefaults] integerForKey:@"HamidTotalPoints"];
    self.progressTitleLabel.text = [NSString stringWithFormat:@"Tu as fini %ld cours.", (long)finishedCount];
    self.progressPointsLabel.text = [NSString stringWithFormat:@"⭐ Tes points : %ld (%ld cours)", (long)points, (long)finishedCount];
}

- (void)openCourseReader:(UIButton *)sender {
    NSDictionary *course = self.coursesData[sender.tag];
    UIViewController *readerVC = [[UIViewController alloc] init];
    readerVC.view.backgroundColor = [UIColor colorWithRed:0.05 green:0.05 blue:0.06 alpha:1.0];
    
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    
    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(20, 45, 90, 36);
    [closeBtn setTitle:@"← Retour" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor orangeColor] forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [closeBtn addTarget:self action:@selector(dismissModal) forControlEvents:UIControlEventTouchUpInside];
    [readerVC.view addSubview:closeBtn];
    
    UILabel *header = [[UILabel alloc] initWithFrame:CGRectMake(20, 90, w - 40, 32)];
    header.text = [NSString stringWithFormat:@"%@ %@", course[@"icon"], course[@"subject"]];
    header.textColor = [UIColor whiteColor];
    header.font = [UIFont boldSystemFontOfSize:24];
    [readerVC.view addSubview:header];
    
    UITextView *textView = [[UITextView alloc] initWithFrame:CGRectMake(20, 132, w - 40, h - 220)];
    textView.backgroundColor = [UIColor colorWithRed:0.10 green:0.10 blue:0.11 alpha:1.0];
    textView.textColor = [UIColor colorWithWhite:0.92 alpha:1.0];
    textView.font = [UIFont systemFontOfSize:16];
    textView.layer.cornerRadius = 14;
    textView.textContainerInset = UIEdgeInsetsMake(16, 14, 16, 14);
    textView.editable = NO;
    textView.text = course[@"content"];
    [readerVC.view addSubview:textView];
    
    UIButton *doneBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    doneBtn.frame = CGRectMake(20, h - 75, w - 40, 50);
    doneBtn.backgroundColor = [UIColor colorWithRed:0.06 green:0.72 blue:0.50 alpha:1.0];
    doneBtn.layer.cornerRadius = 14;
    [doneBtn setTitle:@"✅ Cours terminé (+10 pts)" forState:UIControlStateNormal];
    [doneBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    doneBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [doneBtn addTarget:self action:@selector(completeCourseAction) forControlEvents:UIControlEventTouchUpInside];
    [readerVC.view addSubview:doneBtn];
    
    readerVC.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:readerVC animated:YES completion:nil];
}

- (void)completeCourseAction {
    NSInteger c = [[NSUserDefaults standardUserDefaults] integerForKey:@"HamidFinishedCount"] + 1;
    NSInteger p = [[NSUserDefaults standardUserDefaults] integerForKey:@"HamidTotalPoints"] + 10;
    [[NSUserDefaults standardUserDefaults] setInteger:c forKey:@"HamidFinishedCount"];
    [[NSUserDefaults standardUserDefaults] setInteger:p forKey:@"HamidTotalPoints"];
    [self dismissViewControllerAnimated:YES completion:^{
        [self refreshDashboard];
    }];
}

- (void)mainButtonTapped:(UIButton *)sender {
    if (sender.tag == 1) {
        [self launchQuiz];
    } else if (sender.tag == 2) {
        [self openNotes];
    } else if (sender.tag == 3) {
        [self openChatHamid];
    }
}

- (void)launchQuiz {
    NSArray *questions = @[
        @{@"q": @"En quelle année le Tchad s'est-il rallié à la France Libre ?", @"a": @"1940", @"b": @"1945", @"c": @"1960", @"correct": @"a"},
        @{@"q": @"Qui est l'auteur de 'Je pense, donc je suis' ?", @"a": @"Sigmund Freud", @"b": @"René Descartes", @"c": @"Jean-Paul Sartre", @"correct": @"b"},
        @{@"q": @"Lequel de ces auteurs est un fondateur de la Négritude ?", @"a": @"Aimé Césaire", @"b": @"Victor Hugo", @"c": @"Albert Camus", @"correct": @"a"}
    ];
    NSDictionary *q = questions[arc4random_uniform((uint32_t)questions.count)];
    
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"🎯 QUIZ BAC A4" message:q[@"q"] preferredStyle:UIAlertControllerStyleAlert];
    NSArray *keys = @[@"a", @"b", @"c"];
    for (NSString *k in keys) {
        [alert addAction:[UIAlertAction actionWithTitle:q[k] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            BOOL win = [k isEqualToString:q[@"correct"]];
            if (win) {
                NSInteger p = [[NSUserDefaults standardUserDefaults] integerForKey:@"HamidTotalPoints"] + 5;
                [[NSUserDefaults standardUserDefaults] setInteger:p forKey:@"HamidTotalPoints"];
                [self refreshDashboard];
            }
            UIAlertController *res = [UIAlertController alertControllerWithTitle:win ? @"✅ Bonne réponse !" : @"❌ Mauvaise réponse"
                                                                       message:win ? @"Tu gagnes +5 points !" : @"Révise ta fiche de cours et réessaie."
                                                                preferredStyle:UIAlertControllerStyleAlert];
            [res addAction:[UIAlertAction actionWithTitle:@"Continuer" style:UIAlertActionStyleDefault handler:nil]];
            [self presentViewController:res animated:YES completion:nil];
        }]];
    }
    [alert addAction:[UIAlertAction actionWithTitle:@"Fermer" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)openNotes {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"📝 MES NOTES RAPIDES"
                                                                   message:@"Enregistrées hors-ligne sur ton iPhone"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"HamidPersonalNotes"];
        tf.placeholder = @"Écris tes formules, citations ou dates ici...";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Sauvegarder" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *txt = alert.textFields.firstObject.text ?: @"";
        [[NSUserDefaults standardUserDefaults] setObject:txt forKey:@"HamidPersonalNotes"];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Annuler" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)openChatHamid {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"💬 COACH BAC A4"
                                                                   message:@"Conseil du jour : En Philosophie comme en Français, structure toujours ton devoir en 3 parties (Thèse, Antithèse, Synthèse) et cite au moins deux auteurs précis par copie."
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Compris 👑" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)handleSecretCrownPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan) return;
    
    UIAlertController *lock = [UIAlertController alertControllerWithTitle:@"🔒 ACCÈS PRIVÉ"
                                                                   message:@"Entrez le code administrateur :"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [lock addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.secureTextEntry = YES;
        tf.placeholder = @"Code secret";
    }];
    [lock addAction:[UIAlertAction actionWithTitle:@"Déverrouiller" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *code = lock.textFields.firstObject.text ?: @"";
        if ([code isEqualToString:@"hamide"]) {
            [self openHiddenAdminPanel];
        }
    }]];
    [lock addAction:[UIAlertAction actionWithTitle:@"Annuler" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:lock animated:YES completion:nil];
}

- (void)openHiddenAdminPanel {
    UIAlertController *admin = [UIAlertController alertControllerWithTitle:@"👑 ESPACE SECRET - COURS"
                                                                   message:@"Ajouter un nouveau cours hors-ligne"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [admin addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"Matière (ex: Anglais, Histoire...)";
    }];
    [admin addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"Sous-titre (ex: Chapitre 1 - Grammaire)";
    }];
    [admin addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"Contenu complet du cours...";
    }];
    [admin addAction:[UIAlertAction actionWithTitle:@"➕ Publier le cours" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *subj = admin.textFields[0].text ?: @"";
        NSString *subt = admin.textFields[1].text ?: @"";
        NSString *cont = admin.textFields[2].text ?: @"";
        if (subj.length > 0 && cont.length > 0) {
            NSArray *colors = @[@"#F59E0B", @"#2563EB", @"#10B981", @"#8B5CF6", @"#EC4899"];
            NSString *randColor = colors[self.coursesData.count % colors.count];
            NSDictionary *newCourse = @{
                @"subject": subj,
                @"subtitle": subt.length > 0 ? subt : @"Nouveau cours",
                @"icon": @"📚",
                @"color": randColor,
                @"content": cont
            };
            [self.coursesData addObject:newCourse];
            [[NSUserDefaults standardUserDefaults] setObject:self.coursesData forKey:@"HamidSavedCourses"];
            [self refreshDashboard];
        }
    }]];
    [admin addAction:[UIAlertAction actionWithTitle:@"Fermer" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:admin animated:YES completion:nil];
}

- (void)dismissModal {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
