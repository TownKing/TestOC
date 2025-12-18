//
//  ViewController.m
//  TestOC
//
//  Created by 唐京 on 2025/12/15.
//


#import "ViewController.h"
#import "BTManager.h"

@interface ViewController ()
@property (strong, nonatomic)  UITextView *textview;

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self setupUI];
    
}

- (void)startScan {
    [[BTManager shared] startScan];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(didConnectPeripheral:)
                                                 name:kBTConnectSuccessNotification
                                                   object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(didDiscoverPeripheral:)
                                                 name:kBTDidDiscoverDeviceNotification
                                                   object:nil];
}

- (void)sendDataTest {
    NSData *data = [@"123" dataUsingEncoding:NSUTF8StringEncoding];
    [[BTManager shared] sendData: data];
}

- (void)setupUI {
    UIButton *scanBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [scanBtn setTitle:@"scan" forState:UIControlStateNormal];
    scanBtn.frame = CGRectMake(50, 100, 100, 50);
    [scanBtn addTarget:self action:@selector(startScan) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview: scanBtn];
    
    UIButton *sendBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [sendBtn setTitle:@"send" forState:UIControlStateNormal];
    sendBtn.frame = CGRectMake(250, 100, 100, 50);
    [sendBtn addTarget:self action:@selector(sendDataTest) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview: sendBtn];
    
    self.textview = [[UITextView alloc] initWithFrame:CGRectMake(50, 150, UIScreen.mainScreen.bounds.size.width - 100, UIScreen.mainScreen.bounds.size.height - 300)];
    [self.view addSubview:self.textview];
    
}

- (void)updateLog:(NSString *)log {
    NSString *text = [[log stringByAppendingString:@"\n"] stringByAppendingString: self.textview.text];
    self.textview.text = text;
}


- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

#pragma mark --btmanager notif

- (void)didDiscoverPeripheral:(NSNotification *)notif {
    CBPeripheral *per = notif.userInfo[@"peripheral"];
    [self updateLog: [NSString stringWithFormat:@"%@ :\n  %@\n", per.name, per.identifier.UUIDString]];
    if ([per.name isEqualToString:@"iPhone"] || [per.name containsString:@"Heart"]) {
        [[BTManager shared] connect:per];
    }
}

- (void)didConnectPeripheral:(NSNotification *)notif {
    [self updateLog:@"ready to send data"];
}



@end
