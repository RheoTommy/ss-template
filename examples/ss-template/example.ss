import "./.ss-theme/lib" as m3
import std:graphics/paint as fills

document
  ;; =========================================================
  ;; ss-template + m3e-slide All-Features Showcase
  ;;   Step 1 (Seed):    m3::terracotta | m3::green | m3::teal | m3::blue | m3::violet
  ;;   Step 2 (Variant): .neutral | .default | .expressive  +  .light | .dark
  ;; =========================================================
  ;; m3::<seed>.<variant>.<mode>
  m3::setup_deck!(m3::terracotta.default.light)
  m3::decorate_code!()
end

page cover
  m3::cover!(
    "ss-template",
    "Example Deck",
    "example example, example@example.com"
  )

  m3::footer!(
    "YYYY/MM/DD"
  )
end

page toc_non_highlight
  m3::toc!("Table of Contents", 0)
end

page toc_highlight
  m3::toc!("Table of Contents **with Highlight**")
end

page section
  m3::section!("Page Layouts", "Statements, metrics, text, code and math")
end

page statement
  m3::statement!(
    m3::current_section(),
    <<
      Strong Message

      **Emphasized** & *Italicized* text
    >>,
    "Details"
  )
end

page metric_hero
  m3::metric_hero!(
    m3::current_section(),
    "Metric Value: 12345",
    "Label for Metric",
    "Details"
  )
end

page normal_page
  let h = m3::header!(m3::current_section(), "Markdown and code")
  let text_example = m3::text(<<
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

  let code_highlight_example = m3::code(<<
fn main() {
  println!("Hello, world!");
  dbg!("Debug");
}
  >>,
  "rust",
  "src/main.rs",
  "2,3"
  )

  let code_diff_example = m3::code(<<
fn main() {
-   println!("Hello, world!");
+   println!("Hello, ss!");
}
  >>,
  "diff-rust",
  "src/main.rs"
  )

  let code_example = code_highlight_example // code_diff_example

  m3::split_columns!(h, text_example, code_example, 0.6)
  m3::footer!("Footer Text")
end

page math
  let h = m3::header!(m3::current_section(), "Header Title with Math: $f(x) = x^2 + 2x + 1$")
  let inline_math_example = m3::text(<<
    ## Inline math example
    
    Define $f(x) = x^2 + 2x + 1$ and compute $f(3)$.

    - $\sum_{i=1}^{\infty} \frac{1}{i^2} = \frac{\pi^2}{6}$
  >>)
  
  let block_math_example = m3::text("## Block math example") //
   m3::math(<<
    \begin{aligned}
      I &= \int_{-\infty}^{\infty} e^{-x^2} dx \\
        &= \sqrt{\pi}
    \end{aligned}
  >>)

  m3::split_columns!(h, inline_math_example, block_math_example, 0.6)
end

page toc_section2
  m3::toc!("Table of Contents")
end

page section2
  m3::section!("Components", "Cards, steps and figures")
end

page cards
  let h = m3::header!(m3::current_section(), "Card styles")
  let surface = m3::surface_card("**Surface** — Group related details.")
  let primary = m3::primary_card("**Primary** — Highlight the main result.")
  let secondary = m3::secondary_card("**Secondary** — Add context.")
  let tertiary = m3::tertiary_card("**Tertiary** — Offer another perspective.")

  let row = m3::place_body!(h, surface |=| primary)
  m3::place_body!(row, secondary |=| tertiary)
end

fn step_note(step: Number) -> Text?
  if step >= 2
    return m3::text("Steps 2 and 3 build on the first step.")
  end
  return none
end

page steps
  let h = m3::header!(m3::current_section(), "Step cards")
  stages step { 1:3 }
  let step1 = m3::step_card(
    "1. Title",
    <<
      Detail

      Lorem ipsum dolor sit amet, consectetur adipiscing elit.
    >>,
    step == 1
  )
  let step2 = m3::step_card(
    "2. Title",
    <<
      Detail

      Lorem ipsum dolor sit amet, consectetur adipiscing elit.
    >>,
    step == 2
  )
  let step3 = m3::step_card(
    "3. Title",
    <<
      Detail

      Lorem ipsum dolor sit amet, consectetur adipiscing elit.
    >>,
    step == 3
  )
  let step_cards = (step1 |=| step2 |=| step3)
  let note = step_note(step)

  m3::place_body!(h, step_cards /=/ (note ?? m3::text("")))
end

fn bar!(axis: Placed<PathShape>, x: Number, height: Number, label: String) -> Void
  let bar = rectangle!(56, height, VectorStyle {
    fill = fills::solid_fill(m3::palette().primary)
    stroke = fills::no_stroke()
  })
  ~ bar.center_x == axis.left + x
  ~ bar.bottom == axis.top
  let caption = text!(label, theme_for(pagectx()).text with { size = 20 layout.wrap = WrapMode.off })
  ~ caption.center_x == bar.center_x
  ~ caption.top == axis.bottom - 4
end

page figure
  let h = m3::header!(m3::current_section(), "One chart, two ways")
  let style = theme_for(pagectx()).text with { align = Align.center }
  let left = text("**External SVG**", style)
  let right = text("**Built-in ss shapes**", style)
  let labels = m3::place_body!(h, (left |=| right) with { gap = m3::space_400 })

  let chart = image!("assets/bars.svg", m3::figure_style())
  ~ chart.left == labels.left
  ~ chart.right == labels.center_x - m3::space_200
  ~ chart.top == labels.bottom - m3::space_300

  let ink = VectorStyle {
    fill = fills::solid_fill(m3::palette().on_surface)
    stroke = fills::no_stroke()
  }
  let axis = rectangle!(390, 3, ink)
  let column_width = (m3::page_width - 2 * m3::page_margin_x - m3::space_400) / 2
  ~ axis.center_x == labels.right - column_width / 2
  ~ axis.bottom == chart.bottom + (m3::space_200 + 50)
  let vertical = rectangle!(3, 220, ink)
  ~ vertical.left == axis.left
  ~ vertical.bottom == axis.bottom
  bar!(axis, 68, 80, "Q1")
  bar!(axis, 158, 130, "Q2")
  bar!(axis, 248, 160, "Q3")
  bar!(axis, 338, 200, "Q4")
end
