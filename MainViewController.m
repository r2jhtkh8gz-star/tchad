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
    
    // En-tête HAMID SALAH + Couronne secrète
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
    
    // Badge Couronne Dorée (Appui long 2s = Mode Caché Admin)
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
    
    // Bannière Objectif BAC A4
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
    
    // Titre Mes Matières
    UILabel *secLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, y, w - 40, 24)];
    secLbl.text = @"Mes Matières";
    secLbl.textColor = [UIColor whiteColor];
    secLbl.font = [UIFont boldSystemFontOfSize:18];
    [self.mainScroll addSubview:secLbl];
    
    y += 34;
    
    // Carrousel des Matières
    self.subjectsScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, y, w, 195)];
    self.subjectsScroll.showsHorizontalScrollIndicator = NO;
    [self.mainScroll addSubview:self.subjectsScroll];
    
    y += 212;
    
    // Carte Progression & Points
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
    
    // Boutons d'action principaux : QUIZ, NOTES, CHAT HAMID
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

