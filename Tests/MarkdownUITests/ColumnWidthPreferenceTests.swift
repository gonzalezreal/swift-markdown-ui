#if os(macOS)
  import AppKit
  import SwiftUI
  import XCTest

  @testable import MarkdownUI

  final class ColumnWidthPreferenceTests: XCTestCase {
    func testDisabledWidthDoesNotContributeToMeasurement() {
      let expectation = self.expectation(description: "Observe the enabled column width")
      var columnWidth: CGFloat?

      let view = HStack {
        Color.clear
          .frame(width: 42, height: 1)
          .readWidth(column: 1, enabled: false)
        Color.clear
          .frame(width: 21, height: 1)
          .readWidth(column: 1)
      }
      .onColumnWidthChange { columnWidths in
        guard columnWidth == nil, let width = columnWidths[1] else { return }
        columnWidth = width
        expectation.fulfill()
      }

      let hostingView = NSHostingView(rootView: view)
      hostingView.frame = .init(x: 0, y: 0, width: 63, height: 1)
      hostingView.layoutSubtreeIfNeeded()

      self.wait(for: [expectation], timeout: 5)
      XCTAssertEqual(columnWidth, 21)
    }

    func testStopsWidthPreferencePropagationAfterObservation() {
      let expectation = self.expectation(description: "Observe the inner column width")
      var innerColumnWidth: CGFloat?
      var outerColumnWidths: [Int: CGFloat] = [:]

      let view = Color.clear
        .frame(width: 42, height: 1)
        .readWidth(column: 1)
        .onColumnWidthChange { columnWidths in
          guard innerColumnWidth == nil, let width = columnWidths[1] else { return }
          innerColumnWidth = width
          expectation.fulfill()
        }
        .stopColumnWidthPropagation()
        .onColumnWidthChange { columnWidths in
          outerColumnWidths = columnWidths
        }

      let hostingView = NSHostingView(rootView: view)
      hostingView.frame = .init(x: 0, y: 0, width: 42, height: 1)
      hostingView.layoutSubtreeIfNeeded()

      self.wait(for: [expectation], timeout: 5)
      XCTAssertEqual(innerColumnWidth, 42)
      XCTAssertTrue(outerColumnWidths.isEmpty)
    }
  }
#endif
