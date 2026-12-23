// Copyright 2024–2026 Skip
import Foundation
import SkipBridge
import SkipAndroidBridge
import SwiftJNI
#if canImport(AndroidNative)
import AndroidNative
#endif

public let swiftStringConstant = "s"

public func getStringValue(_ string: String?) -> String? {
    string
}

public func bundleClassName() -> String {
    "\(Bundle.module)"
}

public func getAssetURL(named name: String, in bundle: Bundle? = nil) -> URL? {
    (bundle ?? Bundle.module).url(forResource: name, withExtension: nil)
}

public func getAssetContents(named name: String, in bundle: Bundle? = nil) throws -> Data? {
    guard let url = getAssetURL(named: name, in: bundle) else { return nil }
    return try Data(contentsOf: url)
}

public func userDefaultsClassName() -> String {
    "\(UserDefaults.standard)"
}

public func getStandardUserDefaults() -> Any {
    UserDefaults.standard
}

public func getStringDefault(name: String) -> String? {
    UserDefaults.standard.string(forKey: name)
}

public func setStringDefault(name: String, value: String?) {
    UserDefaults.standard.set(value, forKey: name)
}

public func localizedStringResourceLiteralKey() -> String {
#if os(Android) || ROBOLECTRIC || canImport(Darwin)
    let literal: LocalizedStringResource = "literal"
    return literal.key
#else
    // LocalizedStringResource is unavailable in linux-gnu Foundation (skip export host pass);
    // the key of a string-literal resource is the literal itself.
    return "literal"
#endif
}

public func localizedStringResourceInterpolatedKey() -> String {
    let value = 1
    let interpolation: AndroidLocalizedStringResource = "interpolated \(value)!"
    return interpolation.key
}

public func localizedLiteral() -> String {
    String(localized: "Hello", bundle: .module)
}

public func localizedLiteralWithPercent() -> String {
    String(localized: "100% done", bundle: .module)
}

public func localizedInterpolated(name: String, count: Int) -> String {
    String(localized: "\(name) and \(count) more", bundle: .module)
}

public func localizedInterpolatedUntranslated(count: Int) -> String {
    String(localized: "\(count)% untranslated", bundle: .module)
}

public func localizedPlural(count: Int) -> String {
    String(localized: "\(count) files", bundle: .module)
}

public func localizedDefaultValue(name: String) -> String {
    String(localized: "greeting", defaultValue: "Hi \(name)", bundle: .module)
}

public func localizedDynamicKey(_ key: String) -> String {
    String(localized: String.LocalizationValue(key), bundle: .module)
}

public func mainActorAsyncValue() async -> String {
    await Task.detached {
        await MainActorClass().mainActorValue()
    }.value
}

public func nativeAndroidContextPackageName() throws -> String? {
    #if os(Android)
    return try AndroidContext.application.getPackageName()
    #else
    fatalError("cannot import AndroidNative")
    #endif
}

/// Writes `contents` to a new file in `FileManager.default.temporaryDirectory` and returns its path.
public func writeTemporaryFile(contents: String) throws -> String {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try contents.write(to: url, atomically: false, encoding: .utf8)
    return url.path
}

@MainActor class MainActorClass {
    init() {
    }

    func mainActorValue() -> String {
        "MainActor!"
    }
}
