#import <UIKit/UIKit.h>

@interface MainViewController : UIViewController <UITableViewDelegate, UITableViewDataSource>
@property (strong, nonatomic) UIScrollView *createTabView;
@property (strong, nonatomic) UIView *libraryTabView;
@property (strong, nonatomic) UILabel *navTitleLabel;
@property (strong, nonatomic) UILabel *badgeCountLabel;
@property (strong, nonatomic) UIButton *tabCreateBtn;
@property (strong, nonatomic) UIButton *tabLibraryBtn;

@property (strong, nonatomic) UITextField *nameField;
@property (strong, nonatomic) UITextField *titleField;
@property (strong, nonatomic) UITextField *codesField;
@property (strong, nonatomic) UISegmentedControl *presetSeg;
@property (strong, nonatomic) UISegmentedControl *colorSeg;

@property (strong, nonatomic) UISwitch *socialStyleSwitch;
@property (strong, nonatomic) UISwitch *vipSwitch;
@property (strong, nonatomic) UISwitch *videoSwitch;
@property (strong, nonatomic) UISwitch *fpsSwitch;
@property (strong, nonatomic) UISwitch *scanSwitch;
@property (strong, nonatomic) UISwitch *gtaSwitch;

@property (strong, nonatomic) UITableView *tableView;
@property (strong, nonatomic) NSMutableArray<NSURL *> *generatedFiles;
@end

@implementation MainViewController

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.generatedFiles = [NSMutableArray array];

    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat topH = 96;
    CGFloat tabBarH = 82;

    // 1. Barre de Navigation Supérieure (Style App Native iOS)
    UIView *navBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, topH)];
    navBar.backgroundColor = [UIColor colorWithRed:0.07 green:0.07 blue:0.09 alpha:1.0];
    [self.view addSubview:navBar];

    self.navTitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 50, w - 120, 34)];
    self.navTitleLabel.text = @"Dylib Studio";
    self.navTitleLabel.textColor = [UIColor whiteColor];
    self.navTitleLabel.font = [UIFont systemFontOfSize:26 weight:UIFontWeightBold];
    [navBar addSubview:self.navTitleLabel];

    self.badgeCountLabel = [[UILabel alloc] initWithFrame:CGRectMake(w - 96, 55, 76, 26)];
    self.badgeCountLabel.backgroundColor = [UIColor colorWithRed:1.0 green:0.84 blue:0.0 alpha:0.18];
    self.badgeCountLabel.textColor = [UIColor colorWithRed:1.0 green:0.84 blue:0.0 alpha:1.0];
    self.badgeCountLabel.font = [UIFont boldSystemFontOfSize:12];
    self.badgeCountLabel.textAlignment = NSTextAlignmentCenter;
    self.badgeCountLabel.layer.cornerRadius = 13;
    self.badgeCountLabel.clipsToBounds = YES;
    self.badgeCountLabel.text = @"0 Dylib";
    [navBar addSubview:self.badgeCountLabel];

    // 2. Onglet 1 : Écran de Création (Cartes groupées iOS)
    self.createTabView = [[UIScrollView alloc] initWithFrame:CGRectMake(0, topH, w, h - topH - tabBarH)];
    self.createTabView.showsVerticalScrollIndicator = NO;
    [self.view addSubview:self.createTabView];

    // 3. Onglet 2 : Bibliothèque des Dylibs générés
    self.libraryTabView = [[UIView alloc] initWithFrame:CGRectMake(0, topH, w, h - topH - tabBarH)];
    self.libraryTabView.hidden = YES;
    [self.view addSubview:self.libraryTabView];

    self.tableView = [[UITableView alloc] initWithFrame:self.libraryTabView.bounds style:UITableViewStyleInsetGrouped];
    self.tableView.backgroundColor = [UIColor blackColor];
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    [self.libraryTabView addSubview:self.tableView];

    // 4. Barre d'Onglets Inférieure Native (Tab Bar iOS)
    UIView *tabBar = [[UIView alloc] initWithFrame:CGRectMake(0, h - tabBarH, w, tabBarH)];
    tabBar.backgroundColor = [UIColor colorWithRed:0.08 green:0.08 blue:0.10 alpha:1.0];
    UIView *sep = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 0.5)];
    sep.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.15];
    [tabBar addSubview:sep];
    [self.view addSubview:tabBar];

    self.tabCreateBtn = [self makeTabButton:@"Créer Dylib" symbol:@"hammer.fill" frame:CGRectMake(0, 6, w/2.0, 52) tag:0];
    self.tabLibraryBtn = [self makeTabButton:@"Mes Dylibs" symbol:@"folder.fill" frame:CGRectMake(w/2.0, 6, w/2.0, 52) tag:1];
    [tabBar addSubview:self.tabCreateBtn];
    [tabBar addSubview:self.tabLibraryBtn];

    [self buildCreateCardsWithWidth:w];
    [self selectTab:0];
    [self reloadFiles];
}

// BLOC 2 : Navigation entre les onglets & Cartes Groupées Natives iOS
- (UIButton *)makeTabButton:(NSString *)title symbol:(NSString *)sf frame:(CGRect)f tag:(NSInteger)tag {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
    btn.frame = f;
    btn.tag = tag;
    [btn addTarget:self action:@selector(onTabTapped:) forControlEvents:UIControlEventTouchUpInside];

    if (@available(iOS 13.0, *)) {
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIImageSymbolWeightSemibold];
        UIImage *img = [UIImage systemImageNamed:sf withConfiguration:cfg];
        UIImageView *iv = [[UIImageView alloc] initWithImage:img];
        iv.tag = 10;
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.frame = CGRectMake((f.size.width - 26)/2.0, 4, 26, 24);
        [btn addSubview:iv];
    }

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(0, 30, f.size.width, 16)];
    lbl.tag = 11;
    lbl.text = title;
    lbl.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    lbl.textAlignment = NSTextAlignmentCenter;
    [btn addSubview:lbl];
    return btn;
}

- (void)onTabTapped:(UIButton *)sender {
    [self selectTab:sender.tag];
}

- (void)selectTab:(NSInteger)index {
    UIColor *gold = [UIColor colorWithRed:1.0 green:0.84 blue:0.0 alpha:1.0];
    UIColor *gray = [UIColor colorWithWhite:0.55 alpha:1.0];

    self.createTabView.hidden = (index != 0);
    self.libraryTabView.hidden = (index != 1);
    self.navTitleLabel.text = (index == 0) ? @"Dylib Studio" : @"Mes Dylibs";

    for (UIButton *b in @[self.tabCreateBtn, self.tabLibraryBtn]) {
        BOOL active = (b.tag == index);
        ((UIImageView *)[b viewWithTag:10]).tintColor = active ? gold : gray;
        ((UILabel *)[b viewWithTag:11]).textColor = active ? gold : gray;
    }
    if (index == 1) [self reloadFiles];
}

- (void)buildCreateCardsWithWidth:(CGFloat)w {
    CGFloat pad = 16;
    CGFloat cw = w - (pad * 2);
    CGFloat y = 14;
    UIColor *gold = [UIColor colorWithRed:1.0 green:0.84 blue:0.0 alpha:1.0];

    // Section 1 : Profil rapide en 1 clic
    [self addSectionTitle:@"PROFIL RAPIDE" y:&y width:cw];
    UIView *presetCard = [self makeCardWithFrame:CGRectMake(pad, y, cw, 52)];
    self.presetSeg = [[UISegmentedControl alloc] initWithItems:@[@"Réseaux", @"Jeux", @"GTA", @"Tout-en-Un"]];
    self.presetSeg.frame = CGRectMake(8, 8, cw - 16, 36);
    self.presetSeg.selectedSegmentIndex = 0;
    self.presetSeg.selectedSegmentTintColor = gold;
    [self.presetSeg setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor blackColor]} forState:UIControlStateSelected];
    [self.presetSeg setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor]} forState:UIControlStateNormal];
    [self.presetSeg addTarget:self action:@selector(onPresetChanged:) forControlEvents:UIControlEventValueChanged];
    [presetCard addSubview:self.presetSeg];
    y += 66;

    // Section 2 : Identité & Couleur
    [self addSectionTitle:@"IDENTITÉ DU DYLIB" y:&y width:cw];
    UIView *idCard = [self makeCardWithFrame:CGRectMake(pad, y, cw, 188)];
    self.nameField  = [self addCardInput:idCard row:0 width:cw symbol:@"doc.badge.gearshape.fill" color:[UIColor systemBlueColor] placeholder:@"Nom fichier" text:@"TikTok_VIP"];
    self.titleField = [self addCardInput:idCard row:1 width:cw symbol:@"sparkles" color:[UIColor systemPurpleColor] placeholder:@"Titre du menu" text:@"BAGOU SOCIAL VIP"];
    self.codesField = [self addCardInput:idCard row:2 width:cw symbol:@"key.fill" color:[UIColor systemOrangeColor] placeholder:@"Codes VIP" text:@"Hamid:0,Max:120,Hassan:1440"];

    self.colorSeg = [[UISegmentedControl alloc] initWithItems:@[@"Or", @"Cyan", @"Émeraude", @"Rouge"]];
    self.colorSeg.frame = CGRectMake(12, 142, cw - 24, 34);
    self.colorSeg.selectedSegmentIndex = 0;
    [idCard addSubview:self.colorSeg];
    y += 204;

    // Section 3 : Modules & Fonctions avec icônes Apple colorées
    [self addSectionTitle:@"MODULES INTÉGRÉS" y:&y width:cw];
    UIView *modCard = [self makeCardWithFrame:CGRectMake(pad, y, cw, 6 * 48)];
    self.socialStyleSwitch = [self addCardSwitch:modCard row:0 width:cw symbol:@"square.stack.3d.up.fill" color:[UIColor systemIndigoColor] title:@"Design Réseaux (Verre iOS)" on:YES];
    self.vipSwitch         = [self addCardSwitch:modCard row:1 width:cw symbol:@"lock.shield.fill" color:[UIColor systemOrangeColor] title:@"Sécurité Code VIP" on:YES];
    self.videoSwitch       = [self addCardSwitch:modCard row:2 width:cw symbol:@"arrow.down.to.line.circle.fill" color:[UIColor systemGreenColor] title:@"Vidéo -> Galerie Photos" on:YES];
    self.fpsSwitch         = [self addCardSwitch:modCard row:3 width:cw symbol:@"bolt.fill" color:[UIColor systemYellowColor] title:@"120 FPS + Double Anti-Pub" on:YES];
    self.scanSwitch        = [self addCardSwitch:modCard row:4 width:cw symbol:@"memorychip.fill" color:[UIColor systemTealColor] title:@"Scanner Mémoire RAM" on:NO];
    self.gtaSwitch         = [self addCardSwitch:modCard row:5 width:cw symbol:@"gamecontroller.fill" color:[UIColor systemRedColor] title:@"Cheats GTA + Auto-100" on:NO];
    y += (6 * 48) + 20;

    // Bouton principal d'action natif
    UIButton *genBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    genBtn.frame = CGRectMake(pad, y, cw, 52);
    genBtn.backgroundColor = gold;
    [genBtn setTitle:@"Compiler & Générer le .dylib" forState:UIControlStateNormal];
    [genBtn setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    genBtn.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    genBtn.layer.cornerRadius = 14;
    [genBtn addTarget:self action:@selector(generateDylibOffline) forControlEvents:UIControlEventTouchUpInside];
    [self.createTabView addSubview:genBtn];

    self.createTabView.contentSize = CGSizeMake(w, y + 76);
}

// BLOC 3 : Composants natifs des cartes iOS & Profils automatiques
- (void)addSectionTitle:(NSString *)title y:(CGFloat *)y width:(CGFloat)w {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(24, *y, w - 16, 18)];
    lbl.text = title;
    lbl.textColor = [UIColor colorWithWhite:0.55 alpha:1.0];
    lbl.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.createTabView addSubview:lbl];
    *y += 24;
}

- (UIView *)makeCardWithFrame:(CGRect)f {
    UIView *card = [[UIView alloc] initWithFrame:f];
    card.backgroundColor = [UIColor colorWithRed:0.11 green:0.11 blue:0.13 alpha:1.0];
    card.layer.cornerRadius = 14;
    [self.createTabView addSubview:card];
    return card;
}

- (UIView *)badgeIcon:(NSString *)sf color:(UIColor *)c frame:(CGRect)f {
    UIView *box = [[UIView alloc] initWithFrame:f];
    box.backgroundColor = c;
    box.layer.cornerRadius = 7;
    if (@available(iOS 13.0, *)) {
        UIImage *img = [UIImage systemImageNamed:sf];
        UIImageView *iv = [[UIImageView alloc] initWithImage:img];
        iv.tintColor = [UIColor whiteColor];
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.frame = CGRectMake(5, 5, f.size.width - 10, f.size.height - 10);
        [box addSubview:iv];
    }
    return box;
}

- (UITextField *)addCardInput:(UIView *)card row:(NSInteger)row width:(CGFloat)w symbol:(NSString *)sf color:(UIColor *)c placeholder:(NSString *)ph text:(NSString *)txt {
    CGFloat y = row * 44;
    [card addSubview:[self badgeIcon:sf color:c frame:CGRectMake(12, y + 8, 28, 28)]];

    UITextField *tf = [[UITextField alloc] initWithFrame:CGRectMake(50, y, w - 62, 44)];
    tf.textColor = [UIColor whiteColor];
    tf.font = [UIFont systemFontOfSize:15];
    tf.attributedPlaceholder = [[NSAttributedString alloc] initWithString:ph attributes:@{NSForegroundColorAttributeName: [UIColor grayColor]}];
    tf.text = txt;
    tf.autocorrectionType = UITextAutocorrectionTypeNo;
    [card addSubview:tf];

    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(50, y + 43.5, w - 50, 0.5)];
    line.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.1];
    [card addSubview:line];
    return tf;
}

- (UISwitch *)addCardSwitch:(UIView *)card row:(NSInteger)row width:(CGFloat)w symbol:(NSString *)sf color:(UIColor *)c title:(NSString *)title on:(BOOL)on {
    CGFloat y = row * 48;
    [card addSubview:[self badgeIcon:sf color:c frame:CGRectMake(12, y + 10, 28, 28)]];

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(50, y, w - 115, 48)];
    lbl.text = title;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont systemFontOfSize:15];
    [card addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 63, y + 8.5, 51, 31)];
    sw.on = on;
    sw.onTintColor = [UIColor colorWithRed:1.0 green:0.84 blue:0.0 alpha:1.0];
    [card addSubview:sw];

    if (row < 5) {
        UIView *line = [[UIView alloc] initWithFrame:CGRectMake(50, y + 47.5, w - 50, 0.5)];
        line.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.1];
        [card addSubview:line];
    }
    return sw;
}

- (void)onPresetChanged:(UISegmentedControl *)seg {
    NSInteger idx = seg.selectedSegmentIndex;
    if (idx == 0) { // Réseaux Sociaux (Style Verre iOS + Vidéo Galerie + Anti-Pub)
        self.nameField.text = @"TikTok_Social_VIP";
        self.titleField.text = @"BAGOU SOCIAL VIP";
        [self.socialStyleSwitch setOn:YES animated:YES];
        [self.videoSwitch setOn:YES animated:YES];
        [self.fpsSwitch setOn:YES animated:YES];
        [self.scanSwitch setOn:NO animated:YES];
        [self.gtaSwitch setOn:NO animated:YES];
    } else if (idx == 1) { // Jeux (DLS, eFootball, PUBG, Free Fire)
        self.nameField.text = @"GameMod_VIP";
        self.titleField.text = @"PRO GAME MOD";
        [self.socialStyleSwitch setOn:NO animated:YES];
        [self.videoSwitch setOn:NO animated:YES];
        [self.fpsSwitch setOn:YES animated:YES];
        [self.scanSwitch setOn:YES animated:YES];
        [self.gtaSwitch setOn:NO animated:YES];
    } else if (idx == 2) { // GTA (San Andreas, Vice City)
        self.nameField.text = @"GTA_Master_VIP";
        self.titleField.text = @"GTA CHEATS VIP";
        [self.socialStyleSwitch setOn:NO animated:YES];
        [self.videoSwitch setOn:NO animated:YES];
        [self.fpsSwitch setOn:YES animated:YES];
        [self.scanSwitch setOn:YES animated:YES];
        [self.gtaSwitch setOn:YES animated:YES];
    } else { // Tout-en-Un (Toutes les fonctions activées)
        self.nameField.text = @"AllInOne_VIP";
        self.titleField.text = @"SUPER MOD ALL-IN-ONE";
        [self.socialStyleSwitch setOn:YES animated:YES];
        [self.videoSwitch setOn:YES animated:YES];
        [self.fpsSwitch setOn:YES animated:YES];
        [self.scanSwitch setOn:YES animated:YES];
        [self.gtaSwitch setOn:YES animated:YES];
    }
}

// BLOC 4 : Génération hors-ligne, Bibliothèque native & Partage
- (void)generateDylibOffline {
    [self.view endEditing:YES];
    NSString *tplPath = [[NSBundle mainBundle] pathForResource:@"template" ofType:@"dylib"];
    if (!tplPath) {
        [self showAlert:@"Fichier manquant" message:@"template.dylib n'a pas été trouvé dans le paquet de l'application."];
        return;
    }

    NSMutableData *binData = [NSMutableData dataWithContentsOfFile:tplPath];
    NSData *marker = [@"CFG_START|" dataUsingEncoding:NSUTF8StringEncoding];
    NSRange found = [binData rangeOfData:marker options:0 range:NSMakeRange(0, binData.length)];
    if (found.location == NSNotFound) {
        [self showAlert:@"Erreur moteur" message:@"Signature CFG_START introuvable dans template.dylib."];
        return;
    }

    NSArray *colors = @[@"gold", @"cyan", @"emerald", @"red"];
    NSString *color = colors[self.colorSeg.selectedSegmentIndex];
    NSString *newCfg = [NSString stringWithFormat:@"CFG_START|TITLE=%@|BTN=VIP|COLOR=%@|SOCIAL=%d|VIP=%d|CODES=%@|VIDEO=%d|FPS=%d|AD=%d|SCAN=%d|GTA=%d|AIM=1|SPEED=1|CFG_END",
                        self.titleField.text, color, self.socialStyleSwitch.on, self.vipSwitch.on, self.codesField.text,
                        self.videoSwitch.on, self.fpsSwitch.on, self.fpsSwitch.on, self.scanSwitch.on, self.gtaSwitch.on];

    NSMutableData *patch = [NSMutableData dataWithLength:1024];
    NSData *strBytes = [newCfg dataUsingEncoding:NSUTF8StringEncoding];
    NSUInteger copyLen = MIN(strBytes.length, 1023);
    [patch replaceBytesInRange:NSMakeRange(0, copyLen) withBytes:strBytes.bytes];
    [binData replaceBytesInRange:NSMakeRange(found.location, 1024) withBytes:patch.bytes];

    NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    NSString *cleanName = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (cleanName.length == 0) cleanName = @"CustomDylib";
    if (![cleanName hasSuffix:@".dylib"]) cleanName = [cleanName stringByAppendingString:@".dylib"];

    NSString *outPath = [docs stringByAppendingPathComponent:cleanName];
    [binData writeToFile:outPath atomically:YES];

    [self reloadFiles];
    [self selectTab:1]; // Ouvre directement l'onglet "Mes Dylibs"
    [self showAlert:@"Dylib Prêt !" message:[NSString stringWithFormat:@"%@ a été généré hors-ligne. Appuie dessus pour l'envoyer dans Scarlet ou ESign.", cleanName]];
}

- (void)reloadFiles {
    [self.generatedFiles removeAllObjects];
    NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    NSArray *items = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:docs error:nil];
    for (NSString *f in items) {
        if ([f hasSuffix:@".dylib"]) {
            [self.generatedFiles addObject:[NSURL fileURLWithPath:[docs stringByAppendingPathComponent:f]]];
        }
    }
    self.badgeCountLabel.text = [NSString stringWithFormat:@"%lu Dylib%@", (unsigned long)self.generatedFiles.count, self.generatedFiles.count > 1 ? @"s" : @""];
    [self.tableView reloadData];
}

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)section {
    return self.generatedFiles.count;
}

- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)section {
    return self.generatedFiles.count > 0 ? @"FICHIERS PRÊTS À INJECTER (APPUYER POUR EXPORTER)" : @"AUCUN DYLIB GÉNÉRÉ POUR L'INSTANT";
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"DylibCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"DylibCell"];
    }
    NSURL *fileURL = self.generatedFiles[ip.row];
    NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:fileURL.path error:nil];
    double kb = [attrs fileSize] / 1024.0;

    cell.backgroundColor = [UIColor colorWithRed:0.11 green:0.11 blue:0.13 alpha:1.0];
    cell.textLabel.text = fileURL.lastPathComponent;
    cell.textLabel.textColor = [UIColor whiteColor];
    cell.textLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];

    cell.detailTextLabel.text = [NSString stringWithFormat:@"Taille : %.1f Ko • Prêt pour Scarlet / ESign", kb];
    cell.detailTextLabel.textColor = [UIColor colorWithRed:1.0 green:0.84 blue:0.0 alpha:1.0];

    if (@available(iOS 13.0, *)) {
        cell.imageView.image = [UIImage systemImageNamed:@"shippingbox.fill"];
        cell.imageView.tintColor = [UIColor colorWithRed:1.0 green:0.84 blue:0.0 alpha:1.0];
    }
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSURL *fileURL = self.generatedFiles[ip.row];
    UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:@[fileURL] applicationActivities:nil];
    [self presentViewController:share animated:YES completion:nil];
}

- (void)tableView:(UITableView *)tv commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)ip {
    if (style == UITableViewCellEditingStyleDelete) {
        NSURL *fileURL = self.generatedFiles[ip.row];
        [[NSFileManager defaultManager] removeItemAtURL:fileURL error:nil];
        [self reloadFiles];
    }
}

- (void)showAlert:(NSString *)title message:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

@end
