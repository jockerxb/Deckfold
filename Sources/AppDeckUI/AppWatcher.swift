import Foundation
import CoreServices

/// 监听目录（含子目录）。平时不工作，有变化时系统才通知；2 秒内的变化由 FSEvents 合并成一次。
public final class AppWatcher {
    private var stream: FSEventStreamRef?
    private let onChange: () -> Void

    public init(_ paths: [String], onChange: @escaping () -> Void) {
        self.onChange = onChange
        var ctx = FSEventStreamContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        stream = FSEventStreamCreate(nil, { _, info, _, _, _, _ in
            Unmanaged<AppWatcher>.fromOpaque(info!).takeUnretainedValue().onChange()
        }, &ctx, paths as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 2,
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagWatchRoot))
        if let s = stream {
            FSEventStreamSetDispatchQueue(s, .main)
            FSEventStreamStart(s)
        }
    }
    deinit {
        if let s = stream { FSEventStreamStop(s); FSEventStreamInvalidate(s); FSEventStreamRelease(s) }
    }
}
