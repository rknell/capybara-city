// Godot's take clock provides both the frame timestamps and the offline PCM mix.
// Import modules explicitly so the static object's linker options follow it into Xcode.
@import AVFoundation;
@import AVFAudio;
@import CoreMedia;
@import CoreVideo;
@import GameKit;
@import StoreKit;
@import UIKit;
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
#include <cstdlib>

using namespace godot;

@interface CapyEncodingSession : NSObject
@property (atomic, strong) AVAssetWriter *writer;
@property (atomic, strong) AVAssetWriterInput *video;
@property (atomic, strong) AVAssetWriterInput *audio;
@property (atomic, strong) AVAssetWriterInputPixelBufferAdaptor *adaptor;
@property (atomic, strong) AVAssetReader *reader;
@property (atomic, strong) AVAssetReaderTrackOutput *samples;
@property (atomic, strong) dispatch_queue_t audioQueue;
@property (atomic, strong) NSString *issue;
@property NSInteger width, height, fps, frameCount;
@property BOOL videoEnded, audioEnded, finishing, completed, cancelled;
- (BOOL)open:(NSString *)target sound:(NSString *)sound width:(int)w height:(int)h fps:(int)fps;
- (void)endVideo;
- (void)finalizeWhenReady;
- (void)abort;
@end

@implementation CapyEncodingSession
- (BOOL)open:(NSString *)target sound:(NSString *)sound width:(int)w height:(int)h fps:(int)fps {
	self.width = w;
	self.height = h;
	self.fps = fps;
	NSError *error = nil;
	self.writer = [[AVAssetWriter alloc] initWithURL:[NSURL fileURLWithPath:target] fileType:AVFileTypeMPEG4 error:&error];
	if (!self.writer) { self.issue = error.localizedDescription; return NO; }
	self.writer.shouldOptimizeForNetworkUse = YES;
	self.video = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:@{
		AVVideoCodecKey: AVVideoCodecTypeH264, AVVideoWidthKey: @(w), AVVideoHeightKey: @(h),
		AVVideoCompressionPropertiesKey: @{ AVVideoAverageBitRateKey: @8000000, AVVideoExpectedSourceFrameRateKey: @(fps) }
	}];
	self.adaptor = [AVAssetWriterInputPixelBufferAdaptor assetWriterInputPixelBufferAdaptorWithAssetWriterInput:self.video
		sourcePixelBufferAttributes:@{ (NSString *)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA),
		(NSString *)kCVPixelBufferWidthKey: @(w), (NSString *)kCVPixelBufferHeightKey: @(h),
		(NSString *)kCVPixelBufferIOSurfacePropertiesKey: @{} }];
	AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:sound] options:nil];
	AVAssetTrack *track = [asset tracksWithMediaType:AVMediaTypeAudio].firstObject;
	if (!track) { self.issue = @"The movie soundtrack could not be read."; return NO; }
	self.reader = [[AVAssetReader alloc] initWithAsset:asset error:&error];
	self.samples = [AVAssetReaderTrackOutput assetReaderTrackOutputWithTrack:track outputSettings:@{
		AVFormatIDKey: @(kAudioFormatLinearPCM), AVLinearPCMBitDepthKey: @16,
		AVLinearPCMIsFloatKey: @NO, AVLinearPCMIsBigEndianKey: @NO, AVLinearPCMIsNonInterleaved: @NO
	}];
	self.audio = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeAudio outputSettings:@{
		AVFormatIDKey: @(kAudioFormatMPEG4AAC), AVEncoderBitRateKey: @192000,
		AVNumberOfChannelsKey: @2, AVSampleRateKey: @48000
	}];
	if (!self.reader || ![self.reader canAddOutput:self.samples] || ![self.writer canAddInput:self.video] || ![self.writer canAddInput:self.audio]) {
		self.issue = @"The device could not configure the movie's audio or video codec.";
		return NO;
	}
	[self.reader addOutput:self.samples];
	[self.writer addInput:self.video];
	[self.writer addInput:self.audio];
	if (![self.reader startReading] || ![self.writer startWriting]) {
		self.issue = self.writer.error.localizedDescription ?: self.reader.error.localizedDescription;
		return NO;
	}
	[self.writer startSessionAtSourceTime:kCMTimeZero];
	self.audioQueue = dispatch_queue_create("city.movie.audio", DISPATCH_QUEUE_SERIAL);
	__weak CapyEncodingSession *weak = self;
	[self.audio requestMediaDataWhenReadyOnQueue:self.audioQueue usingBlock:^{
		CapyEncodingSession *session = weak;
		if (!session || session.cancelled || session.audioEnded) return;
		while (session.audio.readyForMoreMediaData && !session.cancelled) {
			CMSampleBufferRef buffer = [session.samples copyNextSampleBuffer];
			if (!buffer) {
				if (session.reader.status == AVAssetReaderStatusFailed) {
					session.issue = session.reader.error.localizedDescription;
				}
				[session.audio markAsFinished];
				session.audioEnded = YES;
				[session finalizeWhenReady];
				break;
			}
			BOOL ok = [session.audio appendSampleBuffer:buffer];
			CFRelease(buffer);
			if (!ok) {
				session.issue = session.writer.error.localizedDescription ?: @"Cannot append soundtrack.";
				[session abort];
				break;
			}
		}
	}];
	return YES;
}
- (void)endVideo {
	[self.video markAsFinished];
	self.videoEnded = YES;
	[self finalizeWhenReady];
}
- (void)finalizeWhenReady {
	@synchronized (self) {
		if (!self.audioEnded || !self.videoEnded || self.finishing || self.cancelled) return;
		self.finishing = YES;
	}
	[self.writer endSessionAtSourceTime:CMTimeMake(self.frameCount, (int32_t)self.fps)];
	[self.writer finishWritingWithCompletionHandler:^{
		if (self.writer.status != AVAssetWriterStatusCompleted) {
			self.issue = self.writer.error.localizedDescription ?: @"Could not finish the movie.";
		}
		self.completed = YES;
	}];
}
- (void)abort {
	@synchronized (self) {
		if (self.cancelled || self.completed) return;
		self.cancelled = YES;
	}
	if (self.reader.status == AVAssetReaderStatusReading) [self.reader cancelReading];
	if (self.writer.status == AVAssetWriterStatusWriting) [self.writer cancelWriting];
}
@end

class CapyMovieWriter : public RefCounted {
	GDCLASS(CapyMovieWriter, RefCounted)
	CapyEncodingSession *__strong session = nil;
	AVAudioRecorder *__strong mic = nil;
	NSString *__strong previousCategory = nil;
	NSString *__strong previousMode = nil;
	AVAudioSessionCategoryOptions previousOptions = 0;
protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("begin", "target", "soundtrack", "width", "height", "fps"), &CapyMovieWriter::begin);
		ClassDB::bind_method(D_METHOD("append", "pixels", "frame"), &CapyMovieWriter::append);
		ClassDB::bind_method(D_METHOD("finish", "frame_count"), &CapyMovieWriter::finish);
		ClassDB::bind_method(D_METHOD("status"), &CapyMovieWriter::status);
		ClassDB::bind_method(D_METHOD("cancel"), &CapyMovieWriter::cancel);
		ClassDB::bind_method(D_METHOD("error_text"), &CapyMovieWriter::error_text);
		ClassDB::bind_method(D_METHOD("share_video", "path"), &CapyMovieWriter::share_video);
		ClassDB::bind_method(D_METHOD("start_voice", "path"), &CapyMovieWriter::start_voice);
		ClassDB::bind_method(D_METHOD("stop_voice"), &CapyMovieWriter::stop_voice);
		ClassDB::bind_method(D_METHOD("microphone_permission"), &CapyMovieWriter::microphone_permission);
	}
public:
	~CapyMovieWriter() { cancel(); stop_voice(); }
	int begin(const String &target, const String &sound, int width, int height, int fps) {
		cancel();
		session = [CapyEncodingSession new];
		return [session open:[NSString stringWithUTF8String:target.utf8().get_data()]
			sound:[NSString stringWithUTF8String:sound.utf8().get_data()] width:width height:height fps:fps] ? OK : FAILED;
	}
	int append(const PackedByteArray &rgba, int frame) {
		if (!session || session.cancelled || session.issue || session.writer.status != AVAssetWriterStatusWriting) return FAILED;
		if (!session.video.readyForMoreMediaData) return ERR_BUSY;
		const int w = (int)session.width, h = (int)session.height;
		if (rgba.size() != int64_t(w) * h * 4) return ERR_INVALID_DATA;
		CVPixelBufferRef pixel = nullptr;
		if (!session.adaptor.pixelBufferPool || CVPixelBufferPoolCreatePixelBuffer(nullptr, session.adaptor.pixelBufferPool, &pixel) != kCVReturnSuccess) return ERR_OUT_OF_MEMORY;
		if (CVPixelBufferLockBaseAddress(pixel, 0) != kCVReturnSuccess) { CVPixelBufferRelease(pixel); return FAILED; }
		auto *out = static_cast<uint8_t *>(CVPixelBufferGetBaseAddress(pixel));
		const auto stride = CVPixelBufferGetBytesPerRow(pixel);
		const auto *source = rgba.ptr();
		for (int y = 0; y < h; y++) {
			auto *row = out + y * stride;
			for (int x = 0; x < w; x++, source += 4, row += 4) {
				row[0] = source[2]; row[1] = source[1]; row[2] = source[0]; row[3] = 255;
			}
		}
		CVPixelBufferUnlockBaseAddress(pixel, 0);
		BOOL ok = [session.adaptor appendPixelBuffer:pixel withPresentationTime:CMTimeMake(frame, (int32_t)session.fps)];
		CVPixelBufferRelease(pixel);
		return ok ? OK : FAILED;
	}
	void finish(int frame_count) {
		// Supply the duration of the final frame, including a one-frame film.
		if (session && session.writer.status == AVAssetWriterStatusWriting) {
			session.frameCount = frame_count;
			[session endVideo];
		}
	}
	int status() const {
		if (!session || session.issue || session.cancelled || session.writer.status == AVAssetWriterStatusFailed) return FAILED;
		return session.completed ? OK : ERR_BUSY;
	}
	String error_text() const {
		return String::utf8((session.issue ?: session.writer.error.localizedDescription ?: @"The iPad could not encode this movie.").UTF8String);
	}
	void cancel() { [session abort]; session = nil; }
	int share_video(const String &path) {
		NSString *file = [NSString stringWithUTF8String:path.utf8().get_data()];
		if (![file.pathExtension.lowercaseString isEqualToString:@"mp4"] ||
			![NSFileManager.defaultManager fileExistsAtPath:file]) return ERR_FILE_NOT_FOUND;
		NSURL *url = [NSURL fileURLWithPath:file];
		auto present = ^BOOL() {
			UIViewController *presenter = nil;
			for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
				if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState != UISceneActivationStateForegroundActive) continue;
				for (UIWindow *window in ((UIWindowScene *)scene).windows) {
					if (window.isKeyWindow) { presenter = window.rootViewController; break; }
				}
				if (presenter) break;
			}
			if (!presenter) return NO;
			while (presenter.presentedViewController) presenter = presenter.presentedViewController;
			UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
			UIPopoverPresentationController *popover = sheet.popoverPresentationController;
			CGRect bounds = presenter.view.bounds;
			popover.sourceView = presenter.view;
			popover.sourceRect = CGRectMake(CGRectGetMidX(bounds), CGRectGetMaxY(bounds) - 8, 1, 1);
			popover.permittedArrowDirections = 0;
			[presenter presentViewController:sheet animated:YES completion:nil];
			return YES;
		};
		if (NSThread.isMainThread) return present() ? OK : ERR_UNAVAILABLE;
		dispatch_async(dispatch_get_main_queue(), ^{ present(); });
		return OK;
	}
	int start_voice(const String &path) {
		if (mic || microphone_permission() != OK) return ERR_UNAUTHORIZED;
		AVAudioSession *audio = AVAudioSession.sharedInstance;
		previousCategory = audio.category;
		previousMode = audio.mode;
		previousOptions = audio.categoryOptions;
		NSError *error = nil;
		if (![audio setCategory:AVAudioSessionCategoryPlayAndRecord mode:AVAudioSessionModeDefault
			options:AVAudioSessionCategoryOptionDefaultToSpeaker error:&error] || ![audio setActive:YES error:&error]) {
			stop_voice();
			return FAILED;
		}
		NSURL *url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:path.utf8().get_data()]];
		mic = [[AVAudioRecorder alloc] initWithURL:url settings:@{
			AVFormatIDKey: @(kAudioFormatLinearPCM), AVLinearPCMBitDepthKey: @16,
			AVSampleRateKey: @48000, AVNumberOfChannelsKey: @1,
			AVLinearPCMIsFloatKey: @NO, AVLinearPCMIsBigEndianKey: @NO
		} error:&error];
		if (![mic record]) { stop_voice(); return FAILED; }
		return OK;
	}
	void stop_voice() {
		[mic stop];
		mic = nil;
		if (previousCategory) {
			[AVAudioSession.sharedInstance setCategory:previousCategory mode:previousMode options:previousOptions error:nullptr];
			previousCategory = nil;
			previousMode = nil;
		}
	}
	int microphone_permission() {
		switch (AVAudioApplication.sharedInstance.recordPermission) {
			case AVAudioApplicationRecordPermissionGranted: return OK;
			case AVAudioApplicationRecordPermissionDenied: return ERR_UNAUTHORIZED;
			default: [AVAudioApplication requestRecordPermissionWithCompletionHandler:^(BOOL granted) {}]; return ERR_BUSY;
		}
	}
};

extern "C" {
void capy_store_configure(const char *);
void capy_store_purchase();
void capy_store_restore();
void capy_store_prepare();
char *capy_store_status();
bool capy_store_multiplayer();
bool capy_store_communication();
}
class CapyPurchases : public RefCounted {
	GDCLASS(CapyPurchases, RefCounted)
protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("configure", "product"), &CapyPurchases::configure);
		ClassDB::bind_method(D_METHOD("purchase"), &CapyPurchases::purchase);
		ClassDB::bind_method(D_METHOD("restore"), &CapyPurchases::restore);
		ClassDB::bind_method(D_METHOD("prepare_multiplayer"), &CapyPurchases::prepare_multiplayer);
		ClassDB::bind_method(D_METHOD("status"), &CapyPurchases::status);
		ClassDB::bind_method(D_METHOD("multiplayer_restricted"), &CapyPurchases::multiplayer_restricted);
		ClassDB::bind_method(D_METHOD("communication_restricted"), &CapyPurchases::communication_restricted);
	}
public:
	void configure(const String &product) { capy_store_configure(product.utf8().get_data()); }
	void purchase() { capy_store_purchase(); }
	void restore() { capy_store_restore(); }
	void prepare_multiplayer() { capy_store_prepare(); }
	String status() const {
		char *raw = capy_store_status();
		String value = raw ? String::utf8(raw) : String();
		free(raw);
		return value;
	}
	bool multiplayer_restricted() const { return capy_store_multiplayer(); }
	bool communication_restricted() const { return capy_store_communication(); }
};
static void initialize_media(ModuleInitializationLevel level) {
	if (level == MODULE_INITIALIZATION_LEVEL_SCENE) {
		ClassDB::register_class<CapyMovieWriter>();
		ClassDB::register_class<CapyPurchases>();
	}
}
static void uninitialize_media(ModuleInitializationLevel level) {}
extern "C" GDExtensionBool GDE_EXPORT capy_movie_media_init(GDExtensionInterfaceGetProcAddress get_proc,
		GDExtensionClassLibraryPtr library, GDExtensionInitialization *initialization) {
	GDExtensionBinding::InitObject init(get_proc, library, initialization);
	init.register_initializer(initialize_media);
	init.register_terminator(uninitialize_media);
	init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init.init();
}
