import std:code/palettes as code_pal
import "./palette" as { Palette }

;; Spacing on an 8pt base: space_100 is one step.
const space_100: Number = 8
const space_200: Number = 16
const space_300: Number = 24
const space_400: Number = 32
const space_600: Number = 48
const space_700: Number = 56
const space_900: Number = 72

const radius_sm: Number = 12
const radius_md: Number = 16
const radius_lg: Number = 24
const radius_pill: Number = 999

;; The frame that every page shares, on the 1280 x 720 page of ss.
const page_width: Number = 1280
const page_margin_x: Number = space_900
const header_top: Number = space_700
const footer_bottom: Number = space_400

type DeckOptions {
  font_family: String = "Noto Sans CJK JP"
  code_font_family: String = "Noto Sans Mono CJK JP"
  body_size: Number = 24
  code_size: Number = 18
  show_page_numbers: Bool = true
  skip_first_page_number: Bool = true
}

fn code_colors_for(p: Palette) -> CodeColors
  if p.is_dark
    return code_pal::code_theme_github_dark().code
  end
  return code_pal::code_theme_github_light().code
end

fn make_theme(p: Palette, opts: DeckOptions = DeckOptions {}) -> Theme
  return default_theme(ThemeOptions {
    font_family = opts.font_family
    code_font_family = opts.code_font_family
    text_color = p.on_surface
    accent_color = p.primary
    muted_color = p.on_surface_variant
  }) with {
    page.background_fill = p.surface

    text.size = opts.body_size
    text.line_height = opts.body_size * 1.5
    text.layout.left_inset = page_margin_x
    text.layout.right_inset = page_margin_x
    text.layout.spacing_after = space_300

    text.headings.h1.size = 42
    text.headings.h1.line_height = 52
    text.headings.h1.font.weight = 700
    text.headings.h1.color = p.on_surface

    text.headings.h2.size = 28
    text.headings.h2.line_height = 38
    text.headings.h2.font.weight = 700
    text.headings.h2.color = p.primary

    text.headings.h3.size = 24
    text.headings.h3.line_height = 34
    text.headings.h3.font.weight = 700
    text.headings.h3.color = p.on_surface

    text.markdown.bold.color = p.primary
    text.markdown.highlight_fill = p.secondary_container
    ;; No inset: the fill and the bar already mark a quote, and with the inset of ss the block
    ;; starts to the right of the text around it.
    text.markdown.quote.inset = 0
    text.markdown.quote.fill = p.surface_container
    text.markdown.quote.color = p.on_surface
    text.markdown.quote.bar.color = p.primary
    text.markdown.quote.bar.width = 4
    text.markdown.quote.radius = radius_sm
    text.markdown.table.header_fill = p.secondary_container
    text.markdown.table.alt_row_fill = p.surface_container_low
    text.markdown.table.border = p.outline_variant

    text.code.size = opts.code_size
    text.code.line_height = opts.code_size + 10
    text.code.chrome.fill = p.surface_container
    text.code.chrome.stroke = p.outline_variant
    text.code.chrome.line_width = 1
    text.code.chrome.radius = radius_md
    text.code.chrome.pad_x = space_300
    text.code.chrome.pad_y = space_200
    text.code.line_highlight_fill = p.secondary_container
    text.code.colors = code_colors_for(p)

    path_shape.fill = solid_fill(p.surface_container)
    path_shape.stroke = vector_stroke(p.primary, 1.8)
  }
end
