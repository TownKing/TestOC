#import <Foundation/Foundation.h>
#import <CoreBluetooth/CoreBluetooth.h>



// 发现设备 (userInfo: @{@"peripheral": p, @"rssi": r})
extern NSString *const kBTDidDiscoverDeviceNotification;
// 连接成功 (userInfo: @{@"peripheral": p})
extern NSString *const kBTConnectSuccessNotification;
// 断开连接 (userInfo: @{@"peripheral": p})
extern NSString *const kBTDisconnectNotification;
// 准备就绪，可以读写了 (无 userInfo)
extern NSString *const kBTReadyToCommunicateNotification;
// 收到数据 (userInfo: @{@"data": data})
extern NSString *const kBTDidReceiveDataNotification;


#define kServiceUUID            @"180D"
#define kWriteCharacteristicUUID @"2A39"
#define kNotifyCharacteristicUUID @"2A37"


@interface BTManager : NSObject

@property (strong, nonatomic)  NSMutableArray<CBPeripheral *> *discoveredDevices;

@property (nonatomic, strong) CBPeripheral *connectedPeripheral;

@property (nonatomic, strong, readonly) CBCharacteristic *writeCharacteristic;

+ (instancetype)shared;

- (void)startScan;
- (void)stopScan;
- (void)connect:(CBPeripheral *)peripheral;
- (void)disconnect;
- (void)sendData:(NSData *)data;

@end
