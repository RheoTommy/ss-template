import std:math as std_math
import std:text as std_text
import "./context" as ctx

;; Harano Aji Gothic, not the Noto Sans CJK JP of the deck: LuaTeX embeds the variable font that
;; nixpkgs ships for Noto only at its Thin weight. Harano Aji Gothic is Source Han Sans rearranged
;; for TeX, and comes with luatexja's fonts.
const japanese_preamble: String = "\usepackage{luatexja-fontspec}\setmainjfont{HaranoAjiGothic-Regular.otf}[BoldFont=HaranoAjiGothic-Bold.otf]"

;; Inline `$...$` and display math take the color of the text around them. `ink_hex` is that
;; color as RRGGBB, because LaTeX cannot read an ss Color.
;;
;; Not pdflatex, the default of ss: on every page after the first, pdfTeX 1.40.27 and 1.40.28
;; (TeX Live 2025) misplace the first glyph when its baseline is at the bottom of the page, and
;; ss sets every formula of a deck as one page of one document, so a deck with two formulas
;; shows one of them cut off at the left. pdfTeX 1.40.29 (TeX Live 2026) fixes it; nixpkgs does
;; not have that version yet. pdflatex also stops at Japanese in a formula.
fn latex_config(ink_hex: String) -> LatexConfig
  return LatexConfig {
    engine = LatexEngine.lualatex
    preamble = japanese_preamble ++ "\everymath{\color[HTML]{" ++ ink_hex ++ "}}\everydisplay{\color[HTML]{" ++ ink_hex ++ "}}"
  }
end

;; LaTeX sets a formula at 10pt, so this scale brings its glyphs to the size of the body text.
const latex_font_size: Number = 10

;; ss enlarges a formula until it is `min_height` tall, which makes the glyph size depend on how
;; tall the formula is. A `min_height` of 1 turns that off, so the scale alone sets the size.
const math_min_height: Number = 1

;; The theme has its own `math` and `text` because ss v0.9.2 cannot theme math: the engine, the
;; color and the size are arguments of each call to the built-in `math` and `text`. These
;; functions pass lualatex with Japanese, the ink of the palette and the size of the body text on
;; every call. When ss gains theming for math, set those through the theme instead, so that decks
;; can use the built-in `math` and `text`.
fn math_config() -> LatexConfig
  return latex_config(ctx::palette().on_surface_hex)
end

fn/! math(source: String, style: ImageStyle? = none) -> Math
  let default_style = ImageStyle { scale = theme_for(pagectx()).text.size / latex_font_size }
  return std_math::math(source, style ?? default_style, math_config(), math_min_height)
end

fn/! text(content: String, style: TextBlockStyle? = none) -> Text
  return std_text::text(content, style, math_config())
end
