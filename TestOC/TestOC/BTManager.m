#import "BTManager.h"
#import <BabyBluetooth/BabyBluetooth.h>

NSString *const kBTDidDiscoverDeviceNotification  = @"kBTDidDiscoverDeviceNotification";
NSString *const kBTConnectSuccessNotification     = @"kBTConnectSuccessNotification";
NSString *const kBTDisconnectNotification         = @"kBTDisconnectNotification";
NSString *const kBTReadyToCommunicateNotification = @"kBTReadyToCommunicateNotification";
NSString *const kBTDidReceiveDataNotification     = @"kBTDidReceiveDataNotification";


@interface BTManager ()
@property (strong, nonatomic)  BabyBluetooth *baby;
@property (assign, nonatomic)  CBManagerState centralState;

@property (nonatomic, strong, readwrite) CBCharacteristic *writeCharacteristic;
@property (nonatomic, strong, readwrite) CBCharacteristic *notifyCharacteristic;
@end

@implementation BTManager

+ (instancetype)shared {
    static BTManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _baby = [BabyBluetooth shareBabyBluetooth];
        [self configBabyBlueTooth];
    }
    return self;
}

- (void)configBabyBlueTooth {    
    __weak typeof(self) weakself = self;
    self.baby = [BabyBluetooth shareBabyBluetooth];
    [self.baby setBlockOnCentralManagerDidUpdateState:^(CBCentralManager *central) {
        __strong typeof(self) strongself = weakself;
        strongself.centralState = central.state;
        [strongself startScan];
    }];
    
    [self.baby setBlockOnDiscoverToPeripherals:^(CBCentralManager *central, CBPeripheral *peripheral, NSDictionary *advertisementData, NSNumber *RSSI) {
        __strong typeof(self) strongself = weakself;
        NSLog(@"find--%@",peripheral.name);
        
        if (![strongself.discoveredDevices containsObject:peripheral]) {
            [strongself.discoveredDevices addObject:peripheral];
        }
        
        [[NSNotificationCenter defaultCenter] postNotificationName:kBTDidDiscoverDeviceNotification
                                                               object:nil
                                                             userInfo:@{@"peripheral": peripheral,
                                                                        @"rssi": RSSI}];
    }];
    
    [self.baby setBlockOnConnected:^(CBCentralManager *central, CBPeripheral *peripheral) {
        __strong typeof(self) strongself = weakself;
        strongself.connectedPeripheral = peripheral;
        
        [[NSNotificationCenter defaultCenter] postNotificationName:kBTConnectSuccessNotification
                                                               object:nil
                                                             userInfo:@{@"peripheral": peripheral}];
    }];
    
    [self.baby setBlockOnFailToConnect:^(CBCentralManager *central, CBPeripheral *peripheral, NSError *error) {
        __strong typeof(self) strongself = weakself;
        strongself.connectedPeripheral = nil;
    }];
    
    [self.baby setBlockOnDiscoverCharacteristics:^(CBPeripheral *peripheral, CBService *service, NSError *error) {
        __strong typeof(self) strongself = weakself;
        if ([service.UUID.UUIDString isEqualToString:kServiceUUID]) {
            for (CBCharacteristic *c in service.characteristics) {
                if ([c.UUID.UUIDString isEqualToString: kWriteCharacteristicUUID]) {
                    strongself.writeCharacteristic = c;
                }
                if ([c.UUID.UUIDString isEqualToString:kNotifyCharacteristicUUID]) {
                    strongself.notifyCharacteristic = c;
                }
            }
        }
        [[NSNotificationCenter defaultCenter] postNotificationName:kBTReadyToCommunicateNotification object:nil];
    }];
    
    [self.baby setBlockOnReadValueForCharacteristic:^(CBPeripheral *peripheral, CBCharacteristic *characteristic, NSError *error) {
        __strong typeof(self) strongself = weakself;
        NSData *data = characteristic.value;
        [[NSNotificationCenter defaultCenter] postNotificationName:kBTDidReceiveDataNotification
                                                                        object:nil
                                                                      userInfo:@{@"data": data}];
    }];
        
    [self.baby setBlockOnDisconnect:^(CBCentralManager *central, CBPeripheral *peripheral, NSError *error) {
        __strong typeof(self) strongself = weakself;
        strongself.connectedPeripheral = nil;
        strongself.writeCharacteristic = nil;
        [[NSNotificationCenter defaultCenter] postNotificationName:kBTDisconnectNotification
                                                               object:nil
                                                             userInfo:@{@"peripheral": peripheral}];
    }];
}

#pragma mark - api

- (void)startScan {
    if (self.centralState == CBManagerStatePoweredOn) {
        self.baby.scanForPeripherals().begin();
    }
}

- (void)stopScan {
    [self.baby cancelScan];
}

- (void)connect:(CBPeripheral *)peripheral {
    [self stopScan];
    CBUUID *serviceUUID = [CBUUID UUIDWithString:kServiceUUID];
    CBUUID *writeUUID = [CBUUID UUIDWithString:kWriteCharacteristicUUID];
    CBUUID *notifUUID = [CBUUID UUIDWithString:kNotifyCharacteristicUUID];
    self.baby.having(peripheral).then.connectToPeripherals().then.discoverServices(@[serviceUUID]).then.discoverCharacteristics(@[writeUUID,notifUUID]).begin();
}

- (void)disconnect {
    if (self.connectedPeripheral) {
        [self.baby cancelPeripheralConnection:self.connectedPeripheral];
    }
}

- (void)sendData:(NSData *)data {
    if (!self.connectedPeripheral || !self.writeCharacteristic) {
        return;
    }
    
    CBCharacteristicWriteType type = CBCharacteristicWriteWithResponse;
    if ((self.writeCharacteristic.properties & CBCharacteristicPropertyWriteWithoutResponse)) {
        type = CBCharacteristicWriteWithoutResponse;
    }
    
    [self.connectedPeripheral writeValue:data
                       forCharacteristic:self.writeCharacteristic
                                    type:type];
}

@end
