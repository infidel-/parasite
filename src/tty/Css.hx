// just enough of a stylesheet to lay the game's windows out as text: from app.css it keeps the few properties
// text can show (colour, rows and columns, hidden, clickable) and answers them per element. no states (hover,
// focus), no pseudo-elements, no media queries

package tty;

import js.html.Element;

// one selector of one rule
typedef _CssRule = {
  selector: String,
  // the selector compiled, on its first use
  test: Element -> Bool,
  // cascade order: specificity first, then the place in the file
  weight: Float,
  props: Map<String, String>,
}

class Css
{
  // rules by the class, #id or tag their last compound names, so an element is tested against a handful
  var rules: Map<String, Array<_CssRule>>;
  var count: Int;
  // the pass's answers: an element's own properties, dropped by reset()
  var cache: js.lib.Map<Element, Map<String, String>>;
  var colors: Map<String, Int>;

  // the properties text can show; custom ones (--x) are kept too
  static var KEEP = [
    'color', 'display', 'visibility', 'opacity', 'cursor', 'flex-direction', 'flex-wrap', 'flex-flow',
    'grid-template-columns', 'justify-content', 'text-align', 'text-transform', 'white-space', 'animation',
    'margin-left', 'margin-right', 'margin', 'padding', 'padding-left', 'padding-right', 'gap', 'column-gap',
    'flex', 'flex-grow', 'font-weight', 'grid-column', 'position', 'pointer-events', 'border',
    'line-clamp', 'margin-block',
  ];
  // the ones a child takes from its parent
  static var INHERITED = [ 'color', 'visibility', 'text-align', 'text-transform', 'white-space', 'cursor', 'font-weight' ];

  // the brightest channel of the darkest text
  static inline var FAINTEST = 110;

  public function new(text: String)
    {
      rules = new Map();
      count = 0;
      colors = new Map();
      parse(text);
      reset();
    }

// forget the answers of the last pass: the page has changed
  public function reset()
    {
      cache = new js.lib.Map();
    }

// add a stylesheet's rules (the game's, then each mod's mod.css)
  public function parse(text: String)
    {
      text = ~/\/\*[\s\S]*?\*\//g.replace(text, '');
      var i = 0;
      while (true)
        {
          var open = text.indexOf('{', i);
          if (open < 0)
            return;
          var selector = StringTools.trim(text.substring(i, open));
          // the matching brace: an @-block holds rules of its own
          var depth = 1;
          var end = open + 1;
          while (depth > 0 && end < text.length)
            {
              var c = StringTools.fastCodeAt(text, end++);
              if (c == '{'.code)
                depth++;
              else if (c == '}'.code)
                depth--;
            }
          i = end;
          // statements with no block (@import x;) end up glued to the next selector
          selector = selector.substr(selector.lastIndexOf(';') + 1);
          if (StringTools.startsWith(StringTools.trim(selector), '@'))
            continue;
          addRule(selector, text.substring(open + 1, end - 1));
        }
    }

// index one rule under each of its selectors
  function addRule(selector: String, body: String)
    {
      var props = new Map();
      var isEmpty = true;
      for (d in body.split(';'))
        {
          var colon = d.indexOf(':');
          if (colon < 0)
            continue;
          var key = StringTools.trim(d.substr(0, colon));
          if (KEEP.indexOf(key) < 0 &&
              !StringTools.startsWith(key, '--'))
            continue;
          props.set(key, StringTools.trim(StringTools.replace(d.substr(colon + 1), '!important', '')));
          isEmpty = false;
        }
      if (isEmpty)
        return;
      for (s in splitTop(selector, ','))
        {
          s = StringTools.trim(s);
          // a state no terminal has, or generated content
          if (~/:(hover|focus|active|before|after|focus-visible|focus-within)|::/.match(s))
            continue;
          var bare = ~/:[a-z-]+(\([^()]*(\([^()]*\)[^()]*)*\))?/g.replace(s, '');
          var last = bare.split(' ').pop().split('>').pop();
          var re = ~/[.#]?[A-Za-z][\w-]*/;
          // the last class or id names the element best, its tag otherwise
          var name = (~/[.#][\w-]+/.match(last) ? last.substr(last.lastIndexOf(last.indexOf('.') >= 0 ? '.' : '#')) : last);
          var key = (s == ':root' ? 'html' : re.match(name) ? re.matched(0) : '*');
          if (!rules.exists(key))
            rules.set(key, []);
          rules.get(key).push({
            selector: s,
            test: null,
            weight: specificity(s) * 100000 + count++,
            props: props,
          });
        }
    }

// split on a separator that is not inside brackets
  public static function splitTop(s: String, sep: String): Array<String>
    {
      var out = [];
      var depth = 0;
      var from = 0;
      for (i in 0...s.length)
        {
          var c = s.charAt(i);
          if (c == '(')
            depth++;
          else if (c == ')')
            depth--;
          else if (c == sep && depth == 0)
            {
              out.push(s.substring(from, i));
              from = i + 1;
            }
        }
      out.push(s.substr(from));
      return out;
    }

// ids, then classes with attributes and pseudo-classes, then tags
  static function specificity(s: String): Int
    {
      function n(re: EReg): Int
        {
          var c = 0;
          re.map(s, function(_) {
            c++;
            return '';
          });
          return c;
        }
      return n(~/#[\w-]+/g) * 10000 + n(~/\.[\w-]+|\[[^\]]+\]|:(?!not|is|where|has)[a-z-]+/g) * 100 + n(~/(^|[ >+~(])[a-z][\w-]*/g);
    }

// the properties set on the element itself, by the rules that match it and its style attribute
  function own(el: Element): Map<String, String>
    {
      var res = cache.get(el);
      if (res != null)
        return res;
      var hits: Array<_CssRule> = [];
      var keys = [ '*', el.tagName.toLowerCase() ];
      if (el.id != '')
        keys.push('#' + el.id);
      for (c in ~/\s+/g.split(el.getAttribute('class') ?? ''))
        if (c != '')
          keys.push('.' + c);
      for (key in keys)
        {
          var list = rules.get(key);
          if (list == null)
            continue;
          for (r in list)
            {
              if (r.test == null)
                r.test = (r.selector == key || r.selector == ':root' ? function(_) return true :
                  js.Syntax.code("globalThis.ttyBoot.matcher({0})", r.selector));
              if (r.test(el))
                hits.push(r);
            }
        }
      hits.sort(function(a, b) return (a.weight < b.weight ? -1 : 1));
      res = new Map();
      for (r in hits)
        for (key => val in r.props)
          res.set(key, val);
      // the style attribute, as text: linkedom's style object is a proxy, slow to walk
      var attr = el.getAttribute('style');
      if (attr != null && attr != '')
        for (d in attr.split(';'))
          {
            var colon = d.indexOf(':');
            if (colon > 0)
              res.set(StringTools.trim(d.substr(0, colon)), StringTools.trim(d.substr(colon + 1)));
          }
      cache.set(el, res);
      return res;
    }

// a property of the element, '' when nothing sets it; an inherited one is looked up the tree
  public function get(el: Element, prop: String): String
    {
      var v = own(el).get(prop);
      if ((v == null || v == '' || v == 'inherit') &&
          (INHERITED.indexOf(prop) >= 0 || StringTools.startsWith(prop, '--')))
        return (el.parentElement != null ? get(el.parentElement, prop) : '');
      if (v == null)
        return '';
      return (v.indexOf('var(') >= 0 ? resolve(el, v) : v);
    }

// a property only when it is set on this very element
  public function getOwn(el: Element, prop: String): String
    {
      return (own(el).exists(prop) ? get(el, prop) : '');
    }

// fill in var(--name, fallback)
  function resolve(el: Element, v: String): String
    {
      for (_ in 0...8)
        {
          var i = v.lastIndexOf('var(');
          if (i < 0)
            return v;
          var end = i + 4;
          var depth = 1;
          while (depth > 0 && end < v.length)
            {
              var c = v.charAt(end++);
              if (c == '(')
                depth++;
              else if (c == ')')
                depth--;
            }
          var args = splitTop(v.substring(i + 4, end - 1), ',');
          var val = get(el, StringTools.trim(args[0]));
          if (val == '' && args.length > 1)
            val = StringTools.trim(args.slice(1).join(','));
          v = v.substr(0, i) + val + v.substr(end);
        }
      return v;
    }

// is the element kept off the page? an entrance animation starts at opacity 0 and ends shown
  public function isHidden(el: Element): Bool
    {
      return get(el, 'display') == 'none' ||
        (get(el, 'opacity') == '0' && (get(el, 'animation') == '' || get(el, 'animation') == 'none'));
    }

// the text colour as 0xRRGGBB, dimmed by the opacity of the element and everything above it; -1 when it paints none
  public function color(el: Element): Int
    {
      var c = parseColor(get(el, 'color'));
      if (c < 0)
        return c;
      var k = 1.0;
      var e = el;
      while (e != null)
        {
          var o = getOwn(e, 'opacity');
          if (o != '' && o != '0')
            k *= Std.parseFloat(o);
          e = e.parentElement;
        }
      c = dim(c, k);
      // black on black reads as nothing: lift the faintest text to legible, in its own hue
      var top = Math.max(c >> 16, Math.max((c >> 8) & 255, c & 255));
      return (top < FAINTEST ? dim(c, FAINTEST / Math.max(top, 1)) : c);
    }

// scale a colour towards black
  public static function dim(c: Int, k: Float): Int
    {
      return (Std.int((c >> 16) * k) << 16) | (Std.int(((c >> 8) & 255) * k) << 8) | Std.int((c & 255) * k);
    }

// a CSS colour over black, -1 when it is transparent or not one
  public function parseColor(s: String): Int
    {
      if (s == '')
        return 0xE1E1E1;
      var known = colors.get(s);
      if (known != null)
        return known;
      var c = -1;
      if (s.charAt(0) == '#')
        {
          var h = s.substr(1);
          if (h.length < 6)
            h = [ for (x in h.split('')) x + x ].join('');
          c = Std.parseInt('0x' + h.substr(0, 6));
          if (h.length == 8)
            c = dim(c, Std.parseInt('0x' + h.substr(6, 2)) / 255);
        }
      else if (StringTools.startsWith(s, 'rgb'))
        {
          var n = [ for (x in ~/[\s,\/]+/g.split(s.substring(s.indexOf('(') + 1, s.lastIndexOf(')')))) Std.parseFloat(x) ];
          c = (Std.int(n[0]) << 16) | (Std.int(n[1]) << 8) | Std.int(n[2]);
          if (n.length > 3)
            c = (n[3] < 0.05 ? -1 : dim(c, Math.max(n[3], 0.35)));
        }
      // the first colour of a mix, at its share
      else if (StringTools.startsWith(s, 'color-mix'))
        {
          var arg = StringTools.trim(splitTop(s.substring(10, s.length - 1), ',')[1]);
          var re = ~/\s+([\d.]+)%$/;
          c = (re.match(arg) ? dim(parseColor(re.matchedLeft()), Math.max(0.35, Std.parseFloat(re.matched(1)) / 100)) :
            parseColor(arg));
        }
      else if (s == 'white')
        c = 0xFFFFFF;
      else if (s != 'transparent')
        c = 0xE1E1E1;
      colors.set(s, c);
      return c;
    }
}
