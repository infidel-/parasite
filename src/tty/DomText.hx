// lays a piece of the game's page out as lines of terminal cells: the text browser under the terminal version.
// it knows blocks, inline text, flex rows and columns, grids, tables and form controls, with tty.Css saying
// which is which, so every window (a mod's too) shows without a line written for it

package tty;

import js.html.Element;
import js.html.InputElement;
import js.html.Node;
import js.html.SelectElement;

// one terminal cell. a wide (CJK) glyph takes two: the second one's ch is ''
typedef _Cell = {
  ch: String,
  fg: Int,
  // -1 for none
  bg: Int,
  bold: Bool,
  // the innermost element drawn here, for the mouse
  el: Element,
}

typedef _Line = Array<_Cell>;

class DomText
{
  public var css: Css;
  // each element's width with no limit on it, for one pass
  var natural: js.lib.Map<Element, Int>;

  // a width that never wraps: the measuring pass
  static inline var FREE = 5000;
  // behind an item that is on, active or selected
  public static inline var BG_ON = 0x3A2A55;
  static var BLOCKS = ~/^(DIV|P|LI|UL|OL|FIELDSET|LEGEND|H[1-6]|HEADER|FOOTER|SECTION|ARTICLE|CENTER|NAV|FORM|HR|DL|DT|DD|PRE)$/;
  static var SKIPPED = ~/^(SVG|STYLE|SCRIPT|CANVAS|IMG|DEFS|HEAD|VIDEO)$/;

  public function new(c: Css)
    {
      css = c;
      reset();
    }

// start a new pass: the page may have changed since the last
  public function reset()
    {
      css.reset();
      natural = new js.lib.Map();
    }

// lay an element out in a width
  public function layout(el: Element, w: Int): Array<_Line>
    {
      var tag = el.tagName.toUpperCase();
      if (SKIPPED.match(tag) ||
          css.isHidden(el) ||
          css.get(el, 'visibility') == 'hidden' ||
          // the corner X: Tty puts it on the frame
          el.classList.contains('win-x'))
        return [];
      var control = getControl(el, tag, w);
      if (control != null)
        return [ control ];
      // a framed box to press reads as a button
      if (isButton(el, tag))
        {
          var lines = arrange(el, tag, FREE);
          if (lines.length == 1 &&
              lines[0].length <= w - 4)
            {
              var line: _Line = [];
              push(line, '[ ', el);
              line = line.concat(lines[0]);
              push(line, ' ]', el);
              // the space beside it is not the button
              return [ align(line, el, w, el.parentElement) ];
            }
        }
      var lines = arrange(el, tag, w);
      // a name with one line to fit in: cut after the last word that does
      if (lines.length > 1 &&
          css.getOwn(el, 'line-clamp') == '1')
        {
          lines = [ lines[0].slice(0, w - 1) ];
          push(lines[0], '…', el);
        }
      // an item to press is as wide as its place, for the mouse and the mark on it
      if (w < FREE &&
          css.getOwn(el, 'cursor').indexOf('pointer') >= 0 &&
          !StringTools.startsWith(displayOf(el, tag), 'inline'))
        for (l in lines)
          pad(l, w, el);
      return lines;
    }

// does the stylesheet draw it as a button? the rows of a list have the hand cursor too, but no frame
  function isButton(el: Element, tag: String): Bool
    {
      return (tag == 'BUTTON' || tag == 'DIV') &&
        css.getOwn(el, 'cursor').indexOf('pointer') >= 0 &&
        ~/^\d+px solid(?! transparent)/.match(css.getOwn(el, 'border')) &&
        el.textContent.length <= 30;
    }

// lay out what is inside an element
  function arrange(el: Element, tag: String, w: Int): Array<_Line>
    {
      var lines = switch (displayOf(el, tag))
        {
          case 'flex', 'inline-flex':
            (StringTools.startsWith(css.get(el, 'flex-direction') + css.get(el, 'flex-flow'), 'column') ?
              flow(el, w, true) : row(el, w));
          case 'grid', 'inline-grid':
            grid(el, w);
          case 'table':
            table(el, w);
          default:
            flow(el, w, false);
        }
      if (isOn(el))
        for (l in lines)
          for (c in l)
            if (c.bg < 0)
              c.bg = BG_ON;
      return lines;
    }

// the width an element takes with no limit on it
  public function naturalWidth(el: Element): Int
    {
      var n = natural.get(el);
      if (n == null)
        {
          n = widest(layout(el, FREE));
          natural.set(el, n);
        }
      return n;
    }

  static function widest(lines: Array<_Line>): Int
    {
      var n = 0;
      for (l in lines)
        if (l.length > n)
          n = l.length;
      return n;
    }

// how the element is laid out: the stylesheet's word, else its tag's
  function displayOf(el: Element, tag: String): String
    {
      var d = css.get(el, 'display');
      if (d != '' && d != 'inherit')
        return d;
      if (tag == 'TABLE')
        return 'table';
      return (BLOCKS.match(tag) ? 'block' : 'inline');
    }

// is the element switched on, open or picked? a terminal has no glow for it
  static function isOn(el: Element): Bool
    {
      // a radio button's own box is hidden: its label is the button
      if (el.tagName == 'LABEL')
        return el.querySelector('input[checked]') != null;
      return el.classList.contains('on') ||
        el.classList.contains('active') ||
        el.classList.contains('selected');
    }

// a form control as one line, null for anything else
  function getControl(el: Element, tag: String, w: Int): _Line
    {
      var s: String = null;
      if (tag == 'INPUT')
        {
          var input: InputElement = cast el;
          s = switch (input.type)
            {
              case 'checkbox': (input.checked ? '[x]' : '[ ]');
              case 'radio': (input.checked ? '(o)' : '( )');
              case 'range':
                var min = Std.parseFloat(input.min);
                var at = Math.round((input.valueAsNumber - min) / (Std.parseFloat(input.max) - min) * 11);
                '<' + StringTools.rpad('', '=', at) + 'O' + StringTools.rpad('', '-', 11 - at) + '>';
              default:
                '[' + StringTools.rpad(input.value == '' ? input.getAttribute('placeholder') ?? '' : input.value, '_', 20) + ']';
            }
        }
      else if (tag == 'TEXTAREA')
        s = (cast el : InputElement).value + '_';
      else if (tag == 'SELECT')
        {
          var select: SelectElement = cast el;
          s = '< ' + optionName(cast select.options[select.selectedIndex]) + ' >';
        }
      // the shared toggle is an empty box the stylesheet paints
      else if (el.classList.contains('win-switch'))
        s = (el.classList.contains('on') ? '[x]' : '[ ]');
      if (s == null)
        return null;
      var line: _Line = [];
      push(line, s, el);
      return line.slice(0, w);
    }

// append a string in an element's look
  function push(line: _Line, s: String, el: Element)
    {
      var fg = css.color(el);
      // gradient text is transparent over a painted background
      var e = el;
      while (fg < 0 && e.parentElement != null)
        {
          e = e.parentElement;
          fg = css.color(e);
        }
      if (fg < 0)
        fg = 0xE1E1E1;
      var weight = css.get(el, 'font-weight');
      var bold = (weight == 'bold' || Std.parseInt(weight) >= 600 ||
        el.tagName == 'B' || el.tagName == 'STRONG');
      put(line, s, fg, -1, bold, el);
    }

// append a string with the look spelled out, one cell a column
  public static function put(line: _Line, s: String, fg: Int, bg: Int, bold: Bool, el: Element)
    {
      // by code point, so a surrogate pair stays whole
      var chars: Array<String> = js.Syntax.code("Array.from({0})", s);
      for (ch in chars)
        {
          var code: Int = js.Syntax.code("{0}.codePointAt(0)", ch);
          // zero-width: marks on the letter before it
          if (code < 32 ||
              code == 0x200B ||
              (code >= 0x300 && code < 0x370) ||
              (code >= 0xFE00 && code < 0xFE10))
            continue;
          line.push({
            ch: ch,
            fg: fg,
            bg: bg,
            bold: bold,
            el: el,
          });
          if (isWide(code))
            line.push({
              ch: '',
              fg: fg,
              bg: bg,
              bold: bold,
              el: el,
            });
        }
    }

// does a terminal draw this glyph two columns wide?
  static function isWide(c: Int): Bool
    {
      return (c >= 0x1100 && c < 0x1160) ||
        (c >= 0x2E80 && c < 0xA4D0) ||
        (c >= 0xAC00 && c < 0xD7A4) ||
        (c >= 0xF900 && c < 0xFB00) ||
        (c >= 0xFE30 && c < 0xFE70) ||
        (c >= 0xFF00 && c < 0xFF61) ||
        (c >= 0xFFE0 && c < 0xFFE7) ||
        (c >= 0x1F300 && c < 0x1FA00) ||
        (c >= 0x20000 && c < 0x30000);
    }

// children one under another, with the inline ones between them run together and wrapped.
// isColumn: a flex column, where every child is a block
  function flow(el: Element, w: Int, isColumn: Bool): Array<_Line>
    {
      var out: Array<_Line> = [];
      var run: _Line = [];
      // is a blank line due before the next text?
      var isGap = false;
      function gap()
        {
          if (isGap &&
              out.length > 0 &&
              out[out.length - 1].length > 0)
            out.push([]);
          isGap = false;
        }
      function flush()
        {
          if (run.length > 0)
            gap();
          for (l in wrap(run, w))
            out.push(align(l, el, w));
          run = [];
        }
      function add(node: Node, parent: Element)
        {
          if (node.nodeType == Node.TEXT_NODE)
            {
              addText(run, node.nodeValue, parent);
              return;
            }
          if (node.nodeType != Node.ELEMENT_NODE)
            return;
          var child: Element = cast node;
          var tag = child.tagName.toUpperCase();
          if (tag == 'BR')
            {
              run.push({
                ch: '\n',
                fg: 0,
                bg: -1,
                bold: false,
                el: parent,
              });
              return;
            }
          if (SKIPPED.match(tag) ||
              css.isHidden(child))
            return;
          // a gauge's fill lies under the line above it
          var fill = getFill(child);
          if (fill >= 0)
            {
              flush();
              if (out.length > 0)
                paintFill(out[out.length - 1], child, fill, w);
              return;
            }

          var display = displayOf(child, tag);
          if (display == 'inline' && !isColumn && getControl(child, tag, w) == null)
            {
              if (isApart(child, 'left'))
                space(run, child);
              for (n in child.childNodes)
                add(n, child);
              if (isApart(child, 'right'))
                space(run, child);
              return;
            }
          var lines = layout(child, w);
          // an inline box that fits a line stays in the text
          if (!isColumn &&
              lines.length <= 1 &&
              (StringTools.startsWith(display, 'inline') || getControl(child, tag, w) != null))
            {
              // boxes keep a space between them, but for a word set letter by letter
              var isApartBox = (display == 'inline' || (lines.length > 0 && lines[0].length > 1));
              if (isApartBox || isApart(child, 'left'))
                space(run, child);
              for (l in lines)
                for (c in l)
                  run.push(c);
              if (isApartBox || isApart(child, 'right'))
                space(run, child);
              return;
            }
          flush();
          // a paragraph set apart from what is around it
          var isParagraph = (css.getOwn(child, 'margin-block') != '');
          isGap = isGap || isParagraph;
          if (lines.length > 0)
            gap();
          for (l in lines)
            out.push(l);
          isGap = isGap || isParagraph;
        }
      for (n in el.childNodes)
        add(n, el);
      flush();
      return out;
    }

// is the element set apart from its neighbour by a margin or padding?
  function isApart(el: Element, side: String): Bool
    {
      for (p in [ 'margin', 'padding' ])
        {
          var v = css.getOwn(el, p + '-' + side);
          if (v == '')
            {
              var parts = css.getOwn(el, p).split(' ');
              v = parts[parts.length > 3 && side == 'left' ? 3 : parts.length > 1 ? 1 : 0];
            }
          if (Std.parseFloat(v) > 0)
            return true;
        }
      return false;
    }

// one space, unless the text already ends in one
  function space(run: _Line, el: Element)
    {
      if (run.length > 0 &&
          run[run.length - 1].ch != ' ' &&
          run[run.length - 1].ch != '\n')
        push(run, ' ', el);
    }

// a plain string as wrapped lines
  public function wrapText(s: String, w: Int): Array<_Line>
    {
      var line: _Line = [];
      put(line, s, 0xE1E1E1, -1, false, null);
      return wrap(line, w);
    }

// append a text node: white space collapsed and letters cased as the stylesheet says
  function addText(run: _Line, s: String, el: Element)
    {
      if (!StringTools.startsWith(css.get(el, 'white-space'), 'pre'))
        {
          s = ~/[ \t\r\n]+/g.replace(s, ' ');
          if (StringTools.startsWith(s, ' ') &&
              (run.length == 0 ||
               run[run.length - 1].ch == ' ' ||
               run[run.length - 1].ch == '\n'))
            s = s.substr(1);
          // the space kept after a box doesn't come before a comma
          if (StringTools.startsWith(s, ',') &&
              run.length > 0 &&
              run[run.length - 1].ch == ' ')
            run.pop();
        }
      if (s == '')
        return;
      var transform = css.get(el, 'text-transform');
      if (transform == 'uppercase')
        s = s.toUpperCase();
      else if (transform == 'lowercase')
        s = s.toLowerCase();
      // a line break kept by white-space: pre
      var parts = s.split('\n');
      for (i in 0...parts.length)
        {
          if (i > 0)
            run.push({
              ch: '\n',
              fg: 0,
              bg: -1,
              bold: false,
              el: el,
            });
          push(run, parts[i], el);
        }
    }

// break a run of cells into lines of at most w, at spaces where it can
  public static function wrap(run: _Line, w: Int): Array<_Line>
    {
      var out: Array<_Line> = [];
      var line: _Line = [];
      var lastSpace = -1;
      function end()
        {
          while (line.length > 0 && line[line.length - 1].ch == ' ')
            line.pop();
          out.push(line);
          line = [];
          lastSpace = -1;
        }
      for (c in run)
        {
          if (c.ch == '\n')
            {
              end();
              continue;
            }
          if (line.length >= w)
            {
              if (c.ch == ' ')
                {
                  end();
                  continue;
                }
              // carry the unfinished word over; a wide glyph never splits from its second cell
              var from = (lastSpace > 0 ? lastSpace + 1 : c.ch == '' ? line.length - 1 : line.length);
              var rest = line.splice(from, line.length - from);
              end();
              line = rest;
            }
          if (c.ch == ' ')
            {
              if (line.length == 0)
                continue;
              lastSpace = line.length;
            }
          line.push(c);
        }
      if (line.length > 0)
        end();
      return out;
    }

// centre or right-align a line as the stylesheet says (not while measuring). padEl: whose the space before it is
  function align(line: _Line, el: Element, w: Int, ?padEl: Element): _Line
    {
      if (w >= FREE)
        return line;
      var a = (el.tagName == 'CENTER' || el.tagName == 'BUTTON' ? 'center' : css.get(el, 'text-align'));
      var n = (a == 'center' ? (w - line.length) >> 1 : a == 'right' ? w - line.length : 0);
      return (n > 0 ? pad([], n, padEl ?? el).concat(line) : line);
    }

// spaces to the end of a line
  public static function pad(line: _Line, w: Int, el: Element): _Line
    {
      while (line.length < w)
        line.push({
          ch: ' ',
          fg: 0,
          bg: -1,
          bold: false,
          el: el,
        });
      return line;
    }

// a picker's choice as it reads, '' for none: linkedom keeps text and label as plain fields
  public static function optionName(op: js.html.OptionElement): String
    {
      return (op == null ? '' : op.textContent != '' ? op.textContent : op.label ?? op.text ?? '');
    }

// a gauge's share, 0..100: a box with no text holding a *-fill element of some % width. -1 for anything else
  function getFill(el: Element): Float
    {
      var f: Element = (~/-fill\b/.match(el.className) ? el : el.querySelector('[class*="-fill"]'));
      if (f == null ||
          StringTools.trim(el.textContent) != '')
        return -1;
      var w = f.style.width;
      return (StringTools.endsWith(w, '%') ? Std.parseFloat(w) : -1);
    }

// paint a gauge behind a line, over the width
  function paintFill(line: _Line, track: Element, fill: Float, w: Int)
    {
      if (w >= FREE)
        return;
      pad(line, w, track);
      var n = Math.round(w * fill / 100);
      for (i in 0...line.length)
        line[i].bg = (i < n ? 0x4A2F6B : 0x1B1D26);
    }

// the children that take part in a row or a grid: shown, in the layout, with something to show.
// a bare text child becomes an item by its parent
  function items(el: Element): Array<{ el: Element, lines: Int -> Array<_Line>, width: Int }>
    {
      var res = [];
      for (n in el.childNodes)
        {
          if (n.nodeType == Node.TEXT_NODE)
            {
              var text: _Line = [];
              addText(text, n.nodeValue, el);
              if (text.length > 0)
                res.push({
                  el: null,
                  lines: function(w: Int) return wrap(text, w),
                  width: text.length,
                });
              continue;
            }
          if (n.nodeType != Node.ELEMENT_NODE)
            continue;
          var child: Element = cast n;
          var fill = getFill(child);
          if (fill >= 0)
            {
              res.push({
                el: child,
                lines: function(w: Int)
                  {
                    var line: _Line = [];
                    paintFill(line, child, fill, w);
                    return [ line ];
                  },
                width: 10,
              });
              continue;
            }
          var width = naturalWidth(child);
          if (width > 0)
            res.push({
              el: child,
              lines: function(w: Int) return layout(child, w),
              width: width,
            });
        }
      return res;
    }

// columns between items: 1 in a tight row, 2 otherwise
  function gapOf(el: Element): Int
    {
      var g = css.get(el, 'gap') + ' ' + css.get(el, 'column-gap');
      return (Std.parseFloat(StringTools.trim(g)) >= 8 ? 2 : 1);
    }

// fit column widths into w by cutting the widest; null when they would get too narrow to read
  static function shrink(widths: Array<Int>, w: Int): Array<Int>
    {
      var sum = 0;
      for (n in widths)
        sum += n;
      if (sum <= w)
        return widths;
      var least = 0;
      for (n in widths)
        least += (n < 10 ? n : 10);
      if (least > w)
        return null;
      // the highest cap that fits
      var cap = w;
      while (true)
        {
          sum = 0;
          for (n in widths)
            sum += (n < cap ? n : cap);
          if (sum <= w)
            return [ for (n in widths) (n < cap ? n : cap) ];
          cap--;
        }
    }

// boxes side by side
  static function beside(cols: Array<Array<_Line>>, widths: Array<Int>, gap: Int, el: Element): Array<_Line>
    {
      var h = 0;
      for (c in cols)
        if (c.length > h)
          h = c.length;
      var out = [];
      for (y in 0...h)
        {
          var line: _Line = [];
          var x = 0;
          for (i in 0...cols.length)
            {
              if (y < cols[i].length &&
                  cols[i][y].length > 0)
                line = pad(line, x, el).concat(cols[i][y]);
              x += widths[i] + gap;
            }
          out.push(line);
        }
      return out;
    }

// a flex row: side by side when it fits, wrapped or narrowed when it does not, stacked when nothing else helps
  function row(el: Element, w: Int): Array<_Line>
    {
      var list = items(el);
      var gap = gapOf(el);
      var out: Array<_Line> = [];
      var sum = -gap;
      for (i in list)
        sum += i.width + gap;

      // a row of short items too long to narrow (the window tabs) wraps like one the stylesheet lets wrap
      var widths = shrink([ for (i in list) i.width ], w - gap * (list.length - 1));
      var isShort = true;
      for (i in list)
        if (i.width > 12)
          isShort = false;
      if (sum > w &&
          (StringTools.startsWith(css.get(el, 'flex-wrap') + css.get(el, 'flex-flow'), 'wrap') ||
           (widths == null && isShort)))
        {
          var from = 0;
          while (from < list.length)
            {
              var to = from;
              var x = 0;
              while (to < list.length &&
                  (to == from || x + list[to].width <= w))
                x += list[to++].width + gap;
              var part = list.slice(from, to);
              var widths = [ for (i in part) (i.width < w ? i.width : w) ];
              out = out.concat(beside([ for (n in 0...part.length) part[n].lines(widths[n]) ], widths, gap, el));
              from = to;
            }
          return out;
        }

      if (widths == null)
        {
          for (i in list)
            out = out.concat(i.lines(w));
          return out;
        }
      // hand the free columns out: to the items that grow, else between them, else around them
      if (sum < w &&
          w < FREE &&
          list.length > 0)
        {
          var free = w - sum;
          var grow = [ for (n in 0...list.length) if (list[n].el != null && isGrowing(list[n].el)) n ];
          var justify = css.get(el, 'justify-content');
          if (grow.length > 0)
            for (n in grow)
              widths[n] += Std.int(free / grow.length);
          else if (justify == 'space-between' && list.length > 1)
            for (n in 0...widths.length - 1)
              widths[n] += Std.int(free / (widths.length - 1));
          else if (justify == 'center' || justify == 'flex-end')
            {
              var n = (justify == 'center' ? free >> 1 : free);
              return [ for (l in beside([ for (n in 0...list.length) list[n].lines(widths[n]) ], widths, gap, el))
                pad([], n, el).concat(l) ];
            }
        }
      return beside([ for (n in 0...list.length) list[n].lines(widths[n]) ], widths, gap, el);
    }

// does a flex item take the free width?
  function isGrowing(el: Element): Bool
    {
      return Std.parseFloat(css.getOwn(el, 'flex-grow')) > 0 ||
        Std.parseFloat(css.getOwn(el, 'flex')) > 0;
    }

// a grid: its track count off the template, then rows with the columns lined up
  function grid(el: Element, w: Int): Array<_Line>
    {
      var tracks = 0;
      for (t in Css.splitTop(StringTools.trim(css.get(el, 'grid-template-columns')), ' '))
        {
          if (t == '')
            continue;
          if (!StringTools.startsWith(t, 'repeat('))
            {
              tracks++;
              continue;
            }
          var n = Std.parseInt(t.substr(7));
          // auto-fill: as many as fit, at some 8 px a letter
          var re = ~/(\d+)px/;
          tracks += (n != null ? n : re.match(t) ? Std.int(Math.max(1, Math.min(w, 160) / (Std.parseInt(re.matched(1)) / 8))) : 1);
        }
      if (tracks < 2)
        return flow(el, w, true);
      var rows = [];
      var row = [];
      for (i in items(el))
        {
          // an item over the whole width is a row of its own
          if (i.el != null &&
              css.getOwn(i.el, 'grid-column').indexOf('-1') >= 0)
            {
              if (row.length > 0)
                rows.push(row);
              rows.push([ i ]);
              row = [];
              continue;
            }
          row.push(i);
          if (row.length == tracks)
            {
              rows.push(row);
              row = [];
            }
        }
      if (row.length > 0)
        rows.push(row);
      return aligned(rows, w, 2, el);
    }

// a table's rows, columns lined up
  function table(el: Element, w: Int): Array<_Line>
    {
      var rows = [];
      for (tr in el.querySelectorAll('tr'))
        rows.push([ for (td in (cast tr : Element).children)
          {
            el: td,
            lines: function(w: Int) return layout(td, w),
            width: naturalWidth(td),
          } ]);
      return aligned(rows, w, 2, el);
    }

// rows of items with their columns lined up; a row of one spans them all
  function aligned(rows: Array<Array<{ el: Element, lines: Int -> Array<_Line>, width: Int }>>, w: Int, gap: Int, el: Element): Array<_Line>
    {
      var widths: Array<Int> = [];
      for (r in rows)
        if (r.length > 1)
          for (n in 0...r.length)
            widths[n] = Std.int(Math.max(widths[n] ?? 0, r[n].width));
      var fit = shrink(widths, w - gap * (widths.length - 1));
      var out: Array<_Line> = [];
      for (r in rows)
        {
          if (r.length > 1 && fit != null)
            out = out.concat(beside([ for (n in 0...r.length) r[n].lines(fit[n]) ], fit, gap, el));
          else
            for (i in r)
              out = out.concat(i.lines(w));
        }
      return out;
    }
}
