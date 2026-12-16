;; The names a deck uses as `m3::<name>`. A module of ss exports an imported name only when the
;; import selects that name, so every public name is listed here; `as *` exports nothing.
import "./palette" as { Palette, ColorFamily }
import "./palettes" as { terracotta, green, teal, blue, violet }
import "./context" as { palette }
import "./theme" as {
  DeckOptions,
  space_100, space_200, space_300, space_400, space_600, space_700, space_900,
  radius_sm, radius_md, radius_lg, radius_pill,
  page_width, page_margin_x
}
import "./layout" as {
  setup_deck!,
  cover!, toc!, section!, current_section, statement!, metric_hero!,
  header!, place_body!, split_columns!, footer!,
  surface_card, primary_card, secondary_card, tertiary_card, step_card, card_style,
  figure_style
}
import "./math" as { math, math!, text, text! }
import "./code" as { code, code!, decorate_code! }
