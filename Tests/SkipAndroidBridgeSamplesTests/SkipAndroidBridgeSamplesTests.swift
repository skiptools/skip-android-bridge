// Copyright 2024–2026 Skip
import Foundation
import SkipBridge
import SkipAndroidBridge
import SkipAndroidBridgeSamples
import XCTest

final class SkipAndroidBridgeSamplesTests: XCTestCase {
    override func setUp() {
        #if SKIP
        loadPeerLibrary(packageName: "skip-android-bridge", moduleName: "SkipAndroidBridgeSamples")

        //try AndroidBridge.initBridge("SkipAndroidBridgeSamples") // doesn't work on Robolectric

        let context = ProcessInfo.processInfo.androidContext
        try AndroidBridgeBootstrap.initAndroidBridge(filesDir: context.getFilesDir().getAbsolutePath(), cacheDir: context.getCacheDir().getAbsolutePath())

        #endif
    }

    func testSimpleConstants() {
        XCTAssertEqual(swiftStringConstant, "s")
    }

    func testFunction() {
        XCTAssertEqual("value", getStringValue("value"))
    }

    func testBundleClassName() throws {
        let className = bundleClassName()
        if isAndroid {
            XCTAssertEqual("AndroidBundle: bundle: class skip.android.bridge.samples._ModuleBundleLocator", className)
        } else if isRobolectric {
            // On Robolectric the module bundle resolves to an AndroidBundle backed by the host
            // filesystem resource bundle (read by our Kotlin Bundle via java.io).
            XCTAssertTrue(className.hasPrefix("AndroidBundle:"), "unexpected bundle class name: \(className)")
        } else {
            #if canImport(Darwin)
            XCTAssertTrue(className.hasPrefix("NSBundle"), "unexpected bundle class name: \(className)")
            #else
            // swift-corelibs-Foundation (linux-gnu host) names the class "Bundle", not Darwin's "NSBundle"
            XCTAssertTrue(className.hasPrefix("NSBundle") || className.hasPrefix("Bundle"), "unexpected bundle class name: \(className)")
            #endif
        }
    }

    func resourceURLTest(name: String, bundle: Bundle?) throws {

        let url = try XCTUnwrap(getAssetURL(named: "\(name).json", in: bundle))
        if isRobolectric || !isJava {
            XCTAssertEqual("file", url.scheme)
            XCTAssertEqual("\(name).json", url.lastPathComponent)
        } else {
            XCTAssertEqual("asset", url.scheme)
            XCTAssertEqual("asset:/skip/android/bridge/samples/Resources/\(name).json", url.absoluteString)
        }

        let expectedContents = "{ \"name\": \"\(name)\" }\n"

        let bridgedData = try XCTUnwrap(getAssetContents(named: "\(name).json", in: bundle))
        XCTAssertEqual(expectedContents, String(data: bridgedData, encoding: .utf8))

        // also try loading localy with the Java side of the URLProtocol
        let localData = try Data(contentsOf: url)
        XCTAssertEqual(expectedContents, String(data: localData, encoding: .utf8))
    }

    func testResourceURL() throws {
        try resourceURLTest(name: "SkipAndroidBridgeSamples", bundle: nil)
    }

    func testResourceURLWithBundleParameter() throws {
        if isRobolectric {
            // The transpiled-Kotlin `Bundle.module` reads via the Android asset context (asset:// URLs)
            // on Robolectric, unlike the native filesystem-backed module bundle; covered on-device.
            throw XCTSkip("Kotlin module bundle uses asset URLs on Robolectric")
        }
        try resourceURLTest(name: "SkipAndroidBridgeSamplesTests", bundle: .module)
    }

    func testUserDefaultsClassName() throws {
        let className = userDefaultsClassName()
        if isAndroid {
            XCTAssertEqual("AndroidUserDefaults: SkipAndroidBridge.UserDefaultsAccess", className)
        }
    }

    func testUserDefaults() throws {
        if isRobolectric {
            // ???
            // SkipBridge/BridgedTypes.swift:189: Fatal error: Unable to bridge Swift instance value of type: NSTaggedPointerString
            throw XCTSkip("unknown error on Robolectric")
        }

        setStringDefault(name: "test", value: "value")
        XCTAssertEqual("value", getStringDefault(name: "test"))

        setStringDefault(name: "test", value: "value2")
        XCTAssertEqual("value2", getStringDefault(name: "test"))

        setStringDefault(name: "test", value: nil)
        XCTAssertEqual(nil, getStringDefault(name: "test"))
    }

    func testUserDefaultsReturnedFromNativeSwift() throws {
        // Returning a native defaults instance exercises its conversion back to Kotlin.
        let defaults = try XCTUnwrap(getStandardUserDefaults() as? UserDefaults)
        let key = "native-defaults-projection-\(UUID().uuidString)"
        defer { defaults.removeObject(forKey: key) }

        defaults.set("projected value", forKey: key)
        XCTAssertEqual("projected value", getStringDefault(name: key))
    }

    func testAndroidContext() throws {
        if !isAndroid {
            throw XCTSkip("no package name on Robolectric")
        }

        // SkipAndroidBridgeSamplesTests.kt testAndroidContext -> SkipAndroidBridgeSamples.kt nativeAndroidContextPackageName -> SkipAndroidBridgeSamples.swift nativeAndroidContextPackageName -> AndroidContext.swift getPackageName()
        XCTAssertEqual("skip.android.bridge.samples.module.test", try nativeAndroidContextPackageName())
    }

    func testTemporaryDirectoryIsWritable() throws {
        // The bootstrap points TMPDIR at the app's cache directory; Foundation's fallback, /data/local/tmp, is not writable
        let path = try writeTemporaryFile(contents: "ABC")
        #if SKIP
        if isAndroid {
            let cacheDir = ProcessInfo.processInfo.androidContext.getCacheDir().getAbsolutePath()
            XCTAssertTrue(path.hasPrefix(cacheDir), "unexpected temporary file path: \(path)")
        }
        #endif
    }

    func testLocalizedStringResource() throws {
        XCTAssertEqual(localizedStringResourceLiteralKey(), "literal")
        XCTAssertEqual(localizedStringResourceInterpolatedKey(), "interpolated %lld!")
    }

    func testStringLocalized() throws {
        if isRobolectric {
            throw XCTSkip("Robolectric on a Darwin host runs Foundation's String(localized:), which does not read the AndroidBundle strings")
        }
        XCTAssertEqual(localizedLiteral(), "Hello, World")
        XCTAssertEqual(localizedLiteralWithPercent(), "Finished (100%)")
        XCTAssertEqual(localizedInterpolated(name: "Ann", count: 2), "Ann plus 2 others")
        XCTAssertEqual(localizedInterpolatedUntranslated(count: 5), "5% untranslated")
        XCTAssertEqual(localizedDefaultValue(name: "Ann"), "Welcome back, Ann")
        XCTAssertEqual(localizedDynamicKey("Hello"), "Hello, World")
        XCTAssertEqual(localizedDynamicKey("Missing"), "Missing")
    }

    func testStringLocalizedPlural() throws {
        if isRobolectric {
            throw XCTSkip("Robolectric on a Darwin host runs Foundation's String(localized:), which does not read the AndroidBundle strings")
        }
        #if !canImport(Darwin) && !os(Android)
        throw XCTSkip("swift-corelibs-foundation does not apply .stringsdict plural rules")
        #else
        XCTAssertEqual(localizedPlural(count: 0), "No files")
        XCTAssertEqual(localizedPlural(count: 1), "1 file")
        XCTAssertEqual(localizedPlural(count: 2), "2 files")
        #endif
    }

    // not working yet…
//    func testMainActorAsync() async throws {
//        let value = await mainActorAsyncValue()
//        XCTAssertEqual("MainActor!", value)
//    }
}
