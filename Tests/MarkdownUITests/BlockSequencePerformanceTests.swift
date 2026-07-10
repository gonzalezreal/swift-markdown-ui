#if os(macOS)
  import AppKit
  import SwiftUI
  import XCTest

  @testable import MarkdownUI

  final class BlockSequencePerformanceTests: XCTestCase {
    func testIdentityBookkeepingPerformance() {
      let recorder = HashInvocationRecorder()
      let elements = Self.makeElements(count: 64, payloadSize: 10_000, recorder: recorder)
      let options = XCTMeasureOptions()
      options.iterationCount = 5

      // Warm SwiftUI and font caches before collecting measurements.
      Self.render(elements)
      recorder.reset()

      self.measure(
        metrics: [XCTClockMetric(), XCTCPUMetric()],
        options: options
      ) {
        Self.render(elements)
      }
    }

    func testRenderingDoesNotHashElementValuesForIdentity() {
      let recorder = HashInvocationRecorder()
      let elements = Self.makeElements(count: 4, payloadSize: 4, recorder: recorder)

      Self.render(elements)

      XCTAssertEqual(recorder.count, 0)
    }

    private static func render(_ elements: [RecursivelyHashableElement]) {
      autoreleasepool {
        let hostingView = NSHostingView(
          rootView: BlockSequence(elements) { _, element in
            Text("Item \(element.id)")
          }
        )
        hostingView.frame = .init(x: 0, y: 0, width: 600, height: 2_000)
        hostingView.layoutSubtreeIfNeeded()
      }
    }

    private static func makeElements(
      count: Int,
      payloadSize: Int,
      recorder: HashInvocationRecorder
    ) -> [RecursivelyHashableElement] {
      let payload = Array(0..<payloadSize)
      return (0..<count).map {
        RecursivelyHashableElement(id: $0, payload: payload, recorder: recorder)
      }
    }
  }

  private struct RecursivelyHashableElement: Hashable {
    let id: Int
    let payload: [Int]
    let recorder: HashInvocationRecorder

    static func == (lhs: Self, rhs: Self) -> Bool {
      lhs.id == rhs.id && lhs.payload == rhs.payload
    }

    func hash(into hasher: inout Hasher) {
      self.recorder.record()
      hasher.combine(self.id)
      hasher.combine(self.payload)
    }
  }

  private final class HashInvocationRecorder {
    private let lock = NSLock()
    private var value = 0

    var count: Int {
      self.lock.withLock { self.value }
    }

    func record() {
      self.lock.withLock {
        self.value += 1
      }
    }

    func reset() {
      self.lock.withLock {
        self.value = 0
      }
    }
  }

  extension NSLock {
    fileprivate func withLock<Result>(_ body: () -> Result) -> Result {
      self.lock()
      defer { self.unlock() }
      return body()
    }
  }
#endif
