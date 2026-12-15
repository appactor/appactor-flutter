import Flutter
import UIKit
import XCTest

@testable import appactor_flutter

class RunnerTests: XCTestCase {

  func testExecuteWithValidArgs() {
    let plugin = AppActorFlutterPlugin()
    let call = FlutterMethodCall(
      methodName: "execute",
      arguments: ["method": "get_sdk_version", "json": "{}"]
    )

    let resultExpectation = expectation(description: "result block must be called.")
    plugin.handle(call) { result in
      XCTAssertFalse((result as AnyObject?) === FlutterMethodNotImplemented)
      resultExpectation.fulfill()
    }
    waitForExpectations(timeout: 5)
  }

  func testCollectIabTcfConsentResolvesThroughNativePlugin() {
    let plugin = AppActorFlutterPlugin()
    let call = FlutterMethodCall(
      methodName: "execute",
      arguments: ["method": "collect_iab_tcf_consent", "json": "{}"]
    )
    let reply = expectation(description: "TCF reply")
    plugin.handle(call) { result in
      defer { reply.fulfill() }
      guard let json = result as? String,
            let envelope = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any] else {
        return XCTFail("Invalid plugin response")
      }
      XCTAssertEqual(envelope["success"] as? Bool, true)
    }
    waitForExpectations(timeout: 5)
  }

  func testUnknownMethodReturnsNotImplemented() {
    let plugin = AppActorFlutterPlugin()
    let call = FlutterMethodCall(methodName: "getPlatformVersion", arguments: [])

    let resultExpectation = expectation(description: "result block must be called.")
    plugin.handle(call) { result in
      XCTAssertTrue((result as AnyObject?) === FlutterMethodNotImplemented)
      resultExpectation.fulfill()
    }
    waitForExpectations(timeout: 1)
  }

  func testExecuteMissingMethodArg() {
    let plugin = AppActorFlutterPlugin()
    let call = FlutterMethodCall(methodName: "execute", arguments: ["json": "{}"])

    let resultExpectation = expectation(description: "result block must be called.")
    plugin.handle(call) { result in
      XCTAssertTrue((result as AnyObject?) === FlutterMethodNotImplemented)
      resultExpectation.fulfill()
    }
    waitForExpectations(timeout: 1)
  }
}
