;; The deck of example.ss again with ss alone: no theme and no parts of this repository.
;; Render the two to see what the theme changes.

page cover
  text!("ss-template")
  heading!("Example Deck")
  text!("example example, example@example.com")
  text!("YYYY/MM/DD")
end

page toc_non_highlight
  toc!("Table of Contents")
end

page toc_highlight
  toc!("Table of Contents **with Highlight**")
end

page section
  heading!("Page Layouts")
  text!("Statements, metrics, text, code and math")
end

page statement
  text!("Page Layouts")
  text!(<<
    Strong Message

    **Emphasized** & *Italicized* text
  >>)
  text!("Details")
end

page metric_hero
  text!("Page Layouts")
  heading!("Metric Value: 12345", 2)
  text!("Label for Metric")
  text!("Details")
end

page normal_page
  text!("Page Layouts")
  let title = heading!("Markdown and code", 2)

  let text_example = text(<<
    ## heading 2

    Lorem ipsum dolor sit amet, consectetur adipiscing elit.

    - Unordered list item 1
    - **Unordered list item 2**

    ### heading 3

    Lorem ipsum dolor sit amet, consectetur adipiscing elit.
    > Lorem ipsum dolor sit amet, consectetur adipiscing elit.

    #### heading 4

    1. Ordered list item 1
    2. *Ordered list item 2*
  >>)

  let code_highlight_example = code(<<
fn main() {
  println!("Hello, world!");
  dbg!("Debug");
}
  >>,
  "rust",
  none,
  "2,3"
  )

  let code_diff_example = code(<<
fn main() {
-   println!("Hello, world!");
+   println!("Hello, ss!");
}
  >>,
  "diff"
  )

  let left = place!(text_example)
  let right = place!(code_highlight_example // code_diff_example)
  ~ left.left == page.left + 96
  ~ left.right == page.left + 740
  ~ right.left == left.right + 32
  ~ right.right == page.right - 96
  ~ left.top == title.bottom - 24
  ~ right.top == left.top

  let footer = text!("Footer Text")
  ~ footer.left == page.left + 96
  ~ footer.bottom == page.bottom + 32
end

page math
  text!("Page Layouts")
  let title = heading!("Header Title with Math: $f(x) = x^2 + 2x + 1$", 2)

  let inline_math_example = text(<<
    ## Inline math example

    Define $f(x) = x^2 + 2x + 1$ and compute $f(3)$.

    - $\sum_{i=1}^{\infty} \frac{1}{i^2} = \frac{\pi^2}{6}$
  >>)

  let block_math_example = text("## Block math example") //
    math(<<
      \begin{aligned}
        I &= \int_{-\infty}^{\infty} e^{-x^2} dx \\
          &= \sqrt{\pi}
      \end{aligned}
    >>)

  let left = place!(inline_math_example)
  let right = place!(block_math_example)
  ~ left.left == page.left + 96
  ~ left.right == page.left + 740
  ~ right.left == left.right + 32
  ~ right.right == page.right - 96
  ~ left.top == title.bottom - 24
  ~ right.top == left.top
end

page toc_section2
  toc!("Table of Contents")
end

page section2
  heading!("Components")
  text!("Cards, steps and figures")
end

page cards
  text!("Components")
  let title = heading!("Card styles", 2)
  let surface = text("**Surface** — Group related details.")
  let primary = text("**Primary** — Highlight the main result.")
  let secondary = text("**Secondary** — Add context.")
  let tertiary = text("**Tertiary** — Offer another perspective.")

  let row1 = place!(surface |=| primary)
  let row2 = place!(secondary |=| tertiary)
  ~ row1.left == page.left + 96
  ~ row1.right == page.right - 96
  ~ row1.top == title.bottom - 32
  ~ row2.left == page.left + 96
  ~ row2.right == page.right - 96
  ~ row2.top == row1.bottom - 32
end

fn step_note(step: Number) -> Text?
  if step >= 2
    return text("Steps 2 and 3 build on the first step.")
  end
  return none
end

fn step_text(title: String, detail: String, active: Bool) -> Text
  if active
    return text("==**" ++ title ++ "**==" ++ NEWLINE ++ NEWLINE ++ detail)
  end
  return text("**" ++ title ++ "**" ++ NEWLINE ++ NEWLINE ++ detail)
end

page steps
  text!("Components")
  let title = heading!("Step cards", 2)
  stages step { 1:3 }
  let step1 = step_text(
    "1. Title",
    <<
      Detail

      Lorem ipsum dolor sit amet, consectetur adipiscing elit.
    >>,
    step == 1
  )
  let step2 = step_text(
    "2. Title",
    <<
      Detail

      Lorem ipsum dolor sit amet, consectetur adipiscing elit.
    >>,
    step == 2
  )
  let step3 = step_text(
    "3. Title",
    <<
      Detail

      Lorem ipsum dolor sit amet, consectetur adipiscing elit.
    >>,
    step == 3
  )
  let note = step_note(step)
  let body = place!((step1 |=| step2 |=| step3) /=/ (note ?? text("")))
  ~ body.left == page.left + 96
  ~ body.right == page.right - 96
  ~ body.top == title.bottom - 32
end

fn bar!(axis: Placed<PathShape>, x: Number, height: Number, label: String) -> Void
  let bar = rectangle!(56, height)
  ~ bar.center_x == axis.left + x
  ~ bar.bottom == axis.top
  let caption = text!(label, theme_for(pagectx()).text with { size = 20 layout.wrap = WrapMode.off })
  ~ caption.center_x == bar.center_x
  ~ caption.top == axis.bottom - 4
end

page figure
  text!("Components")
  let title = heading!("One chart, two ways", 2)
  let style = theme_for(pagectx()).text with { align = Align.center }
  let left = text("**External SVG**", style)
  let right = text("**Built-in ss shapes**", style)
  let labels = place!((left |=| right) with { gap = 32 })
  ~ labels.left == page.left + 96
  ~ labels.right == page.right - 96
  ~ labels.top == title.bottom - 32

  let chart = image!("assets/bars.svg")
  ~ chart.left == labels.left
  ~ chart.right == labels.center_x - 16
  ~ chart.top == labels.bottom - 24

  let axis = rectangle!(390, 3)
  let column_width = (1280 - 2 * 96 - 32) / 2
  ~ axis.center_x == labels.right - column_width / 2
  ~ axis.bottom == chart.bottom + 50
  let vertical = rectangle!(3, 220)
  ~ vertical.left == axis.left
  ~ vertical.bottom == axis.bottom
  bar!(axis, 68, 80, "Q1")
  bar!(axis, 158, 130, "Q2")
  bar!(axis, 248, 160, "Q3")
  bar!(axis, 338, 200, "Q4")
end
