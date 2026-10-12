import Foundation

struct InlineTextStyles {
  let code: TextStyle
  let emphasis: TextStyle
  let strong: TextStyle
  let strikethrough: TextStyle
  let underline: TextStyle
  let mark: TextStyle
  let superscriptStyle: TextStyle
  let subscriptStyle: TextStyle
  let link: TextStyle
}

extension InlineTextStyles {
  init(theme: Theme) {
    self.init(
      code: theme.code,
      emphasis: theme.emphasis,
      strong: theme.strong,
      strikethrough: theme.strikethrough,
      underline: theme.underline,
      mark: theme.mark,
      superscriptStyle: theme.superscriptStyle,
      subscriptStyle: theme.subscriptStyle,
      link: theme.link
    )
  }
}
