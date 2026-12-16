import std:document/content as { heading_text }
import "./palette" as { Palette }
import "./theme" as th
import "./context" as ctx
import "./math" as math

;; --- Shared styles and placement ---

fn regular(t: Theme, pt: Number, leading: Number, ink: Color) -> TextBlockStyle
  return t.text with { size = pt line_height = leading color = ink }
end

fn bold(t: Theme, pt: Number, leading: Number, ink: Color) -> TextBlockStyle
  return regular(t, pt, leading, ink) with { font.weight = 700 }
end

const pill_line_height: Number = 20
const pill_pad_y: Number = 6

fn pill_style(t: Theme, fill: Color, ink: Color) -> TextBlockStyle
  return bold(t, 15, pill_line_height, ink) with {
    layout.wrap = WrapMode.off
    chrome.fill = fill
    chrome.radius = th::radius_pill
    chrome.pad_x = th::space_200
    chrome.pad_y = pill_pad_y
  }
end

fn primary_pill(label: String) -> Text
  let p = ctx::palette()
  return text(label, pill_style(theme_for(pagectx()), p.primary_container, p.on_primary_container))
end

fn tertiary_pill(label: String) -> Text
  let p = ctx::palette()
  return text(label, pill_style(theme_for(pagectx()), p.tertiary_container, p.on_tertiary_container))
end

fn span_margins!<T>(item: Placed<T>) -> Void
  ~ item.left == page.left + th::page_margin_x
  ~ item.right == page.right - th::page_margin_x
end

fn place_centered!<T>(item: T, shift_y: Number = 0) -> Void
  let placed = place!(item)
  span_margins!(placed)
  ~ placed.center_y == page.center_y + shift_y
end

;; --- Deck setup ---

fn add_pageno!(target: Page, idx: Number, p: Palette, opts: th::DeckOptions) -> Void
  if !opts.show_page_numbers
    return
  end
  if opts.skip_first_page_number
    if idx == 1
      return
    end
  end
  let style = pill_style(theme_for(target), p.secondary_container, p.on_secondary_container) with {
    size = 14
    line_height = 18
    chrome.pad_y = 5
  }
  let badge = place_on!(target, PageNumber { style = style })
  target ~ badge.right == target.right - th::page_margin_x
  target ~ badge.bottom == target.bottom + th::footer_bottom
end

;; Call inside `document ... end`.
fn setup_deck!(p: Palette, opts: th::DeckOptions = th::DeckOptions {}) -> Void
  theme!(th::make_theme(p, opts))
  ctx::register_palette!(p)
  vflow_doc(LayoutPolicy.top)
  hflow_doc(LayoutPolicy.left)
  foreach_enumerate(doc_pages(), (pg: Page, idx: Number) |-> add_pageno!(pg, idx, p, opts))
end

;; --- Whole-page parts ---

fn cover!(kicker: String, title: String, author: String) -> Void
  let p = ctx::palette()
  let t = theme_for(pagectx())
  let hero = text(title, bold(t, 56, 68, p.on_surface))
  let speaker = text(author, regular(t, 24, 34, p.on_surface_variant) with { font.weight = 500 })
  place_centered!((tertiary_pill(kicker) // hero // speaker) with { gap = th::space_300 }, th::space_200)
end

const kicker_gap: Number = th::space_200
const kicker_band: Number = pill_line_height + pill_pad_y * 2 + kicker_gap

;; Workaround: ss v0.9.2 Heading has no LatexConfig. Use heading again for page headers
;; when ss can theme inline math in headings.
fn header_title(title: String) -> Text
  let p = ctx::palette()
  return heading_text(title, 2, bold(theme_for(pagectx()), 42, 52, p.on_surface)) with {
    content.config = math::latex_config(p.on_surface_hex)
    semantics = TextSemantics { role = SemanticRole.heading heading_level = 2 }
  }
end

fn format_two_digit(n: Number) -> String
  if n < 10
    return "0" ++ str(n)
  end
  return str(n)
end

;; A table-of-contents row is one line plus its vertical padding; rows sit flush at this pitch.
const toc_row_line_height: Number = th::space_400
const toc_row_pitch: Number = toc_row_line_height + th::space_200 * 2

fn toc_row_style(t: Theme, p: Palette, idx: Number, current: Number) -> TextBlockStyle
  let base = t.text with {
    size = 26
    line_height = toc_row_line_height
    layout.wrap = WrapMode.off
    chrome.radius = th::radius_md
    chrome.pad_x = th::space_300
    chrome.pad_y = th::space_200
  }
  if idx == current
    return base with {
      color = p.on_primary_container
      markdown.bold.color = p.on_primary_container
      font.weight = 700
      chrome.fill = p.primary_container
    }
  end
  if idx < current
    return base with { color = p.on_surface_variant markdown.bold.color = p.on_surface_variant }
  end
  return base with { color = p.on_surface markdown.bold.color = p.primary }
end

fn section_headings() -> Selection<Placed<Heading>>
  return filter(select<Heading>(docctx()), (item: Placed<Heading>) |-> item.value.level == 1)
end

fn current_section(fallback: String = "") -> String
  let here = page_index(pagectx())
  let prior = filter(section_headings(), (h: Placed<Heading>) |-> page_index(h.page) < here)
  if selection_empty(prior)
    return fallback
  end
  let n = selection_count(prior)
  let last = filter(prior, (h: Placed<Heading>) |-> (number_of(h, prior) ?? 0) == n)
  return first(last).value.title
end

fn place_toc_row!(anchor: Placed<Text>, item: Placed<Heading>, idx: Number, current: Number, p: Palette) -> Void
  let label = "**" ++ format_two_digit(idx) ++ "**　" ++ item.value.title
  let row = place!(text(label, toc_row_style(theme_for(pagectx()), p, idx, current), LatexConfig {}, TextParseMode.inline))
  span_margins!(row)
  ~ row.top == anchor.bottom - (th::space_400 + (idx - 1) * toc_row_pitch)
end

;; `current` is the number of the section to emphasize, and 0 emphasizes none. Without it, that is
;; the section that starts after this page: a table of contents is shown again to open a section.
;; Not built on the standard `toc`: that renders all entries into one Text, so a single entry
;; cannot be styled.
fn toc!(title: String = "Contents", current: Number? = none) -> Void
  let p = ctx::palette()
  let here = page_index(pagectx())
  ;; The title is a Text, not a Heading: toc! reads every Heading of the document, so placing
  ;; one here makes the call depend on its own result (ExecutionDependencyCycle).
  let h = place!(header_title(title))
  span_margins!(h)
  ;; No kicker: the title of a table of contents already says what the page is. The space of
  ;; the kicker stays empty, so that the title is where `header!` puts it on the other pages.
  ;; In parentheses: ss v0.9.2 takes all that follows `page.top -` as one offset, so
  ;; `page.top - a - b` places the title at a - b from the top.
  ~ h.top == page.top - (th::header_top + kicker_band)
  let sections = section_headings()
  let started = selection_count(filter(sections, (item: Placed<Heading>) |-> page_index(item.page) <= here))
  let emphasized = current ?? (started + 1)
  foreach_enumerate(sections, (item: Placed<Heading>, idx: Number) |-> place_toc_row!(h, item, idx, emphasized, p))
end

type SectionPill {
  p: Palette
  num: String? = none
}

fn display(self: Placed<SectionPill>) -> Text
  let n = number_of(self, select<SectionPill>(self.document)) ?? 1
  let label = self.value.num ?? format_two_digit(n)
  return text("SECTION " ++ label, pill_style(theme_for(self.page), self.value.p.primary_container, self.value.p.on_primary_container))
end

;; The title is a level-1 Heading: `toc!` lists these.
fn section!(title: String, subtitle: String = "", num: String? = none) -> Void
  let p = ctx::palette()
  let t = theme_for(pagectx())
  let head = heading(title, 1, bold(t, 50, 62, p.on_surface))
  let sub = text(subtitle, regular(t, 24, 34, p.on_surface_variant))
  place_centered!((SectionPill { p = p num = num } // head // sub) with { gap = th::space_300 })
end

fn statement!(kicker: String, message: String, detail: String = "") -> Void
  let p = ctx::palette()
  let t = theme_for(pagectx())
  let main_msg = text(message, bold(t, 46, 60, p.on_surface))
  let sub = text(detail, regular(t, 22, 34, p.on_surface_variant))
  place_centered!((tertiary_pill(kicker) // main_msg // sub) with { gap = th::space_400 })
end

fn metric_hero!(kicker: String, value: String, label: String, detail: String = "") -> Void
  let p = ctx::palette()
  let t = theme_for(pagectx())
  let num = text(value, bold(t, 88, 96, p.primary))
  let title = text(label, bold(t, 34, 46, p.on_surface))
  let sub = text(detail, regular(t, 20, 30, p.on_surface_variant))
  place_centered!((tertiary_pill(kicker) // num // title // sub) with { gap = th::space_300 })
end

;; --- Content-page frame ---

fn header!(kicker: String, title: String) -> Placed<Group<Text, Text>>
  let h = place!((primary_pill(kicker) // header_title(title)) with { gap = kicker_gap })
  span_margins!(h)
  ~ h.top == page.top - th::header_top
  return h
end

;; Compose columns with `|=|` before passing them in.
;; `above` is the header, or an earlier body block to continue under.
fn place_body!<A, T>(above: Placed<A>, item: T, top_gap: Number = th::space_400) -> Placed<T>
  let placed = place!(item)
  span_margins!(placed)
  ~ placed.top == above.bottom - top_gap
  return placed
end

fn split_columns!<A, L, R>(above: Placed<A>, left: L, right: R, left_ratio: Number = 0.4, gap: Number = th::space_400) -> Void
  let left_w = (th::page_width - th::page_margin_x * 2 - gap) * left_ratio
  let l = place!(left)
  let r = place!(right)
  ~ l.left == page.left + th::page_margin_x
  ~ l.right == l.left + left_w
  ~ r.left == l.right + gap
  ~ r.right == page.right - th::page_margin_x
  ~ l.top == above.bottom - th::space_400
  ~ r.top == l.top
end

fn footer!(content: String) -> Placed<Text>
  let note = text!(content, regular(theme_for(pagectx()), 15, 20, ctx::palette().on_surface_variant))
  ~ note.left == page.left + th::page_margin_x
  ~ note.bottom == page.bottom + th::footer_bottom
  return note
end

;; --- Components ---

fn card_style(t: Theme, fill: Color, ink: Color, stroke: Color? = none, accent: Color? = none, line_width: Number = 1.2) -> TextBlockStyle
  return regular(t, 22, 34, ink) with {
    headings.h1.color = ink
    headings.h2.color = accent ?? ink
    headings.h3.color = ink
    markdown.bold.color = accent ?? ink
    chrome.fill = fill
    chrome.stroke = stroke
    chrome.line_width = line_width
    chrome.radius = th::radius_lg
    chrome.pad_x = th::space_300
    chrome.pad_y = th::space_300
  }
end

;; Inline math in a card takes the ink of the card, not of the page, so each card passes its own.
fn card(content: String, ink_hex: String, style: TextBlockStyle) -> Text
  return text(content, style, math::latex_config(ink_hex))
end

fn surface_card(content: String) -> Text
  let p = ctx::palette()
  return card(content, p.on_surface_hex, card_style(theme_for(pagectx()), p.surface_container, p.on_surface, none, p.primary))
end

fn primary_card(content: String) -> Text
  let p = ctx::palette()
  return card(content, p.on_primary_container_hex, card_style(theme_for(pagectx()), p.primary_container, p.on_primary_container, p.primary, none, 1.8))
end

fn secondary_card(content: String) -> Text
  let p = ctx::palette()
  ;; The theme fills `==highlight==` and table headers with secondary_container, which would
  ;; vanish on this card.
  return card(content, p.on_secondary_container_hex, card_style(theme_for(pagectx()), p.secondary_container, p.on_secondary_container) with {
    markdown.highlight_fill = p.surface
    markdown.table.header_fill = p.surface
  })
end

fn tertiary_card(content: String) -> Text
  let p = ctx::palette()
  return card(content, p.on_tertiary_container_hex, card_style(theme_for(pagectx()), p.tertiary_container, p.on_tertiary_container))
end

fn step_style(t: Theme, fill: Color, ink: Color, stroke: Color, accent: Color, line_width: Number) -> TextBlockStyle
  return card_style(t, fill, ink, stroke, accent, line_width) with {
    size = 19
    line_height = 28
    chrome.radius = th::radius_md
    chrome.pad_x = th::space_200
    chrome.pad_y = th::space_200
  }
end

fn step_card(title: String, detail: String, active: Bool) -> Text
  let p = ctx::palette()
  let t = theme_for(pagectx())
  let body = "**" ++ title ++ "**" ++ NEWLINE ++ NEWLINE ++ detail
  if active
    return card(body, p.on_primary_container_hex, step_style(t, p.primary_container, p.on_primary_container, p.primary, p.on_primary_container, 2.2))
  end
  return card(body, p.on_surface_hex, step_style(t, p.surface_container, p.on_surface, p.outline_variant, p.primary, 1))
end

fn figure_style(scale_val: Number = 1.0) -> ImageStyle
  let p = ctx::palette()
  return ImageStyle {
    scale = scale_val
    chrome = BoxStyle {
      fill = p.figure_surface
      stroke = p.outline_variant
      line_width = 1.2
      radius = th::radius_md
      pad_x = th::space_200
      pad_y = th::space_200
    }
  }
end
