;; `m3::code` is a code block with a band for the file name and the language, and with line
;; numbers. It is a value, so it goes into a group like the built-in `code`.
import std:code as std_code
import "./palette" as { Palette }
import "./theme" as th
import "./context" as ctx

const band_height: Number = 36
const label_line_height: Number = 20
const corner: Number = th::radius_md

;; Six backticks, not three, so that a source with a Markdown fence in it stays one block.
const fence: String = "``````"

;; A no-break space (U+00A0). ss has no escape for it, and Markdown drops a paragraph that is empty
;; or holds only spaces.
const nbsp: String = " "

type CodeBlock {
  source: String
  language: String
  title: String
  highlight_lines: String
  p: Palette
}

;; The newline anchors the match at the start of a single line.
fn starts_with(line: String, prefix: String) -> Bool
  return str_contains(NEWLINE ++ line, NEWLINE ++ prefix)
end

fn is_diff(language: String) -> Bool
  return starts_with(language ++ "-", "diff-")
end

fn syntax(language: String) -> String
  if is_diff(language)
    return str_after(language, "diff-")
  end
  return language
end

;; The value shows as one text: a paragraph as tall as the band, then the source as a fenced block.
;; A group of a band, a gutter and a `Code` would need no drawing pass, but a cell of `|=|` gives a
;; nested group its full height and the block sinks to the bottom of the cell.
fn display(self: Placed<CodeBlock>) -> Text
  let v = self.value
  ;; Keep the ranges on the fence for ss to validate against the original source.
  let info = replace(syntax(v.language) ++ " {" ++ v.highlight_lines ++ "}", " {}", "")
  let t = theme_for(self.page)
  return text(nbsp ++ NEWLINE ++ NEWLINE ++ fence ++ info ++ NEWLINE ++ v.source ++ NEWLINE ++ fence, t.text with {
    line_height = band_height
    markdown.block_gap = 0
    code.chrome.fill = none
    code.line_highlight_fill = none
    ;; Workaround: ss v0.9.2 adds the box of a fenced block to the page even when it has no fill
    ;; and no stroke (src/render/compile/items.zig:2770), and the next fill on the page then paints
    ;; it over the code. A stroke in the color of the panel under it paints the box and shows
    ;; nothing. Set `stroke = none` when ss skips an unpainted box.
    code.chrome.stroke = v.p.surface_container_low
    code.chrome.radius = corner
    code.chrome.pad_x = t.text.code.size * 2 + 20
  })
end

;; The palette goes into the value because `display` must be pure and cannot read the document.
fn/! code(source: String, language: String = "", title: String = "", highlight_lines: String = "") -> CodeBlock
  return CodeBlock { source = source language = language title = title highlight_lines = highlight_lines p = ctx::palette() }
end

;; ss v0.9.2 has no loop, no recursion and no function that splits or measures a string, so the
;; lines are counted by halving: `count16` tests for 16 more lines, `count8` for 8, and so on. The
;; count stops at 32 lines, which is more than a page holds.
fn skip1(s: String) -> String = str_after(s, NEWLINE)
fn skip2(s: String) -> String = skip1(skip1(s))
fn skip4(s: String) -> String = skip2(skip2(s))
fn skip8(s: String) -> String = skip4(skip4(s))
fn skip16(s: String) -> String = skip8(skip8(s))

fn count1(s: String, n: Number) -> Number
  if str_contains(s, NEWLINE)
    return n + 1
  end
  return n
end

fn count2(s: String, n: Number) -> Number
  if str_contains(skip1(s), NEWLINE)
    return count1(skip2(s), n + 2)
  end
  return count1(s, n)
end

fn count4(s: String, n: Number) -> Number
  if str_contains(skip2(skip1(s)), NEWLINE)
    return count2(skip4(s), n + 4)
  end
  return count2(s, n)
end

fn count8(s: String, n: Number) -> Number
  if str_contains(skip4(skip2(skip1(s))), NEWLINE)
    return count4(skip8(s), n + 8)
  end
  return count4(s, n)
end

fn count16(s: String, n: Number) -> Number
  if str_contains(skip8(skip4(skip2(skip1(s)))), NEWLINE)
    return count8(skip16(s), n + 16)
  end
  return count8(s, n)
end

;; Four monospace columns keep single and double digits aligned without a left inset.
const numbers_to_34: String = <<
   1
   2
   3
   4
   5
   6
   7
   8
   9
  10
  11
  12
  13
  14
  15
  16
  17
  18
  19
  20
  21
  22
  23
  24
  25
  26
  27
  28
  29
  30
  31
  32
  33
  34
>>

fn line_numbers(source: String) -> String
  let next = count16(source, 1) + 1
  if next < 10
    return str_before(numbers_to_34, NEWLINE ++ "   " ++ str(next) ++ NEWLINE)
  end
  return str_before(numbers_to_34, NEWLINE ++ "  " ++ str(next) ++ NEWLINE)
end

fn label(t: Theme, content: String, ink: Color) -> Text
  let style = t.text with {
    font = t.text.code.font
    size = 14
    line_height = label_line_height
    color = ink
    layout.wrap = WrapMode.off
  }
  return text(content, style, LatexConfig {}, TextParseMode.plain)
end

fn fill_box(t: Theme, fill: Color, radius: Number = corner) -> Text
  return text("", t.text with { size = 1 line_height = 1 chrome.fill = fill chrome.radius = radius })
end

fn span_block!<T>(pg: Page, child: Placed<T>, item: Placed<CodeBlock>) -> Void
  pg ~ child.left == item.left
  pg ~ child.right == item.right
end

;; Workaround: ss v0.9.2 has one highlight color per block. Until it supports per-line
;; colors, paint behind the code using the same fixed line height as the line numbers.
fn diff_row!(item: Placed<CodeBlock>, source: String, offset: Number) -> Void
  let line = str_before(source, NEWLINE)
  if starts_with(line, "+")
    paint_row!(item, offset, true)
  end
  if starts_with(line, "-")
    paint_row!(item, offset, false)
  end
end

fn paint_row!(item: Placed<CodeBlock>, offset: Number, added: Bool) -> Void
  let pg = item.page
  let t = theme_for(pg)
  let height = t.text.code.line_height ?? 28
  let row = place_on!(pg, fill_box(t, diff_color(added, item.value.p.is_dark), 0))
  span_block!(pg, row, item)
  pg ~ row.top == item.top - (band_height + t.text.code.chrome.pad_y + offset * height)
  pg ~ row.bottom == row.top - height
end

fn diff_color(added: Bool, dark: Bool) -> Color
  if added
    if dark
      return c"#183A2B"
    end
    return c"#DCFCE7"
  end
  if dark
    return c"#50252B"
  end
  return c"#FFE1E1"
end

;; The same 32-line limit as line_numbers keeps the traversal finite without recursion.
fn diff2!(item: Placed<CodeBlock>, source: String, offset: Number) -> Void
  diff_row!(item, source, offset)
  diff_row!(item, skip1(source), offset + 1)
end

fn diff4!(item: Placed<CodeBlock>, source: String, offset: Number) -> Void
  diff2!(item, source, offset)
  diff2!(item, skip2(source), offset + 2)
end

fn diff8!(item: Placed<CodeBlock>, source: String, offset: Number) -> Void
  diff4!(item, source, offset)
  diff4!(item, skip4(source), offset + 4)
end

fn diff16!(item: Placed<CodeBlock>, source: String, offset: Number) -> Void
  diff8!(item, source, offset)
  diff8!(item, skip8(source), offset + 8)
end

fn diff32!(item: Placed<CodeBlock>, source: String, offset: Number) -> Void
  diff16!(item, source, offset)
  diff16!(item, skip16(source), offset + 16)
end

fn decorate!(item: Placed<CodeBlock>) -> Void
  let pg = item.page
  let t = theme_for(pg)
  let v = item.value
  let band = place_on!(pg, fill_box(t, v.p.surface_container_high))
  let panel = place_on!(pg, fill_box(t, v.p.surface_container_low))
  if is_diff(v.language)
    diff32!(item, v.source, 0)
  end
  let title = place_on!(pg, label(t, v.title, v.p.on_surface_variant))
  let language = place_on!(pg, label(t, v.language, v.p.on_surface_variant))
  ;; ss highlights the content width. Use the full panel for the number column so
  ;; the built-in range parser paints through both margins behind the source.
  let numbers = place_on!(pg, std_code::code(line_numbers(v.source), "plain", t.text with {
    code.colors.plain = v.p.outline
    code.chrome = BoxStyle {}
  }, v.highlight_lines))
  ;; The band reaches down behind the panel, so that the round top corners of the panel show the
  ;; color of the band and not the page.
  span_block!(pg, band, item)
  pg ~ band.top == item.top
  pg ~ band.bottom == item.top - (band_height + corner * 2)
  span_block!(pg, panel, item)
  pg ~ panel.top == item.top - band_height
  pg ~ panel.bottom == item.bottom
  pg ~ title.left == item.left + th::space_200
  pg ~ title.top == item.top - (band_height - label_line_height) / 2
  pg ~ language.right == item.right - th::space_200
  pg ~ language.top == title.top
  span_block!(pg, numbers, item)
  pg ~ numbers.top == item.top - (band_height + t.text.code.chrome.pad_y)
end

;; Draws the band, the panel, the labels and the line numbers of every `m3::code` in the deck. A
;; `display` returns one object or one group, and a group cannot put an object behind or over
;; another, so these are placed here, once the blocks have their frames. ss draws what the
;; `document` block places before what the pages place, which puts them under the code.
;;
;; Call it in the `document` block as a statement of its own. Inside `setup_deck!` it makes a
;; dependency cycle: that statement would both set the theme and read the objects that the theme
;; lays out.
fn decorate_code!() -> Void
  foreach(select<CodeBlock>(docctx()), decorate!)
end
