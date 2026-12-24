// options window — instrument module cards

package ui;

import l10n.Loc;
import js.Browser;
import js.html.DivElement;
import js.html.InputElement;
import js.html.SelectElement;
import js.html.OptionElement;

import game.Game;

class Options extends UIWindow
{
  var body: DivElement;          // .options-body (holds cards)
  var spoonString: String;
  var cards: Array<_OptCardUI>;
  var cardBody: DivElement;      // current card's body while building
  var cardCount: DivElement;     // current card's count chip
  var cardRows: Int;
  static inline var MAX_OPEN = 2;

  public function new(g: Game)
    {
      super(g, 'window-options');
      spoonString = '';
      cards = [];

      addCorners();

      // titlebar with clickable OPTIONS letters (SPOON easter egg)
      var titlebar = Browser.document.createDivElement();
      titlebar.className = 'options-titlebar';
      var title = Browser.document.createDivElement();
      title.id = 'window-options-title';
      title.className = 'options-title';
      titlebar.appendChild(title);
      window.appendChild(titlebar);
      for (letter in 'OPTIONS'.split(''))
        {
          var l = Browser.document.createSpanElement();
          l.innerHTML = letter;
          l.onclick = function (e) {
            spoonString += letter;
            if (spoonString.length > 5)
              spoonString = spoonString.substr(1, 6);
            if (spoonString != 'SPOON')
              return;
            game.ui.state = UISTATE_SPOON;
          }
          title.appendChild(l);
        }

      body = Browser.document.createDivElement();
      body.className = 'options-body';
      window.appendChild(body);

      // ---- AUDIO ----
      addCard(T('Audio'));
      addOptSlider(T('Music volume'), game.config.musicVolume, 0, 100, 1, 'int', '',
        function (v) {
          game.config.set('musicVolume', '' + Std.int(v), false);
          game.scene.sounds.musicVolumeChanged();
        });
      addOptSlider(T('Effects volume'), game.config.effectsVolume, 0, 100, 1, 'int', '',
        function (v) {
          game.config.set('effectsVolume', '' + Std.int(v), false);
        });
      addOptSlider(T('Ambience volume'), game.config.ambientVolume, 0, 100, 1, 'int', '',
        function (v) {
          game.config.set('ambientVolume', '' + Std.int(v), false);
          game.scene.sounds.ambientVolumeChanged();
        });

      // ---- VIDEO ----
      addCard(T('Video'));
      addOptRadio(T('FPS cap'), [30, 60, 75, 90, 144], game.config.vidFpsCap,
        function (v) game.config.set('vidFpsCap', '' + v, true));
      addOptToggle(T('Show FPS counter'), 'vidShowFps', game.config.vidShowFps,
        function (on) game.ui.hud.topbar.ensureFps());
      addOptSelect(T('Antialiasing'), 'vidAntialias', [
          { title: T('Off'), val: '0', isSelected: (game.config.vidAntialias == 0) },
          { title: '2×', val: '2', isSelected: (game.config.vidAntialias == 2) },
          { title: '4×', val: '4', isSelected: (game.config.vidAntialias == 4) },
          { title: '8×', val: '8', isSelected: (game.config.vidAntialias == 8) },
        ],
        function (val) {
          game.config.set('vidAntialias', val, true);
          game.scene.view3d.setAA(Std.parseInt(val));
        });
      // ordered cheapest -> most expensive, like the antialiasing row above
      addOptSelect(T('Render scale'), 'vidRenderScale', [
          { title: '50%', val: '50', isSelected: (game.config.vidRenderScale == 50) },
          { title: '75%', val: '75', isSelected: (game.config.vidRenderScale == 75) },
          { title: '100%', val: '100', isSelected: (game.config.vidRenderScale == 100) },
          { title: '125%', val: '125', isSelected: (game.config.vidRenderScale == 125) },
          { title: '150%', val: '150', isSelected: (game.config.vidRenderScale == 150) },
          { title: '200%', val: '200', isSelected: (game.config.vidRenderScale == 200) },
        ],
        function (val) {
          game.config.set('vidRenderScale', val, true);
          game.scene.view3d.setRenderScale(Std.parseInt(val) / 100);
        });
      // changing this recompiles every lit material (NUM_SPOT_LIGHTS is in the program key), so it
      // stalls for a moment on apply — acceptable here, never during play
      addOptSelect(T('Lamp lights'), 'vidLampLights', [
          { title: T('Off'), val: '0', isSelected: (game.config.vidLampLights == 0) },
          { title: '4', val: '4', isSelected: (game.config.vidLampLights == 4) },
          { title: '8', val: '8', isSelected: (game.config.vidLampLights == 8) },
          { title: '12', val: '12', isSelected: (game.config.vidLampLights == 12) },
        ],
        function (val) {
          game.config.set('vidLampLights', val, true);
          game.scene.view3d.setLampLights(Std.parseInt(val));
        });
      // tone-map exposure as a percentage of the authored value. a live uniform, so it previews as the
      // slider moves; not saved per tick (the window close/Enter/Escape writes it, like the volumes)
      addOptSlider(T('Brightness'), game.config.vidBrightness, 50, 150, 5, 'int', '%',
        function (v) {
          game.config.set('vidBrightness', '' + Std.int(v), false);
          game.scene.view3d.setExposure(Std.int(v));
        });
      // the two post-process passes, both plain enabled flips (see render.View.setBloom/setAO)
      addOptToggle(T('Bloom'), 'vidBloom', game.config.vidBloom,
        function (on) game.scene.view3d.setBloom(on));
      addOptToggle(T('Ambient occlusion'), 'vidAO', game.config.vidAO,
        function (on) game.scene.view3d.setAO(on));

      // ---- INTERFACE ----
      addCard(T('Interface'));
      // language selector: a change reloads the game, so every window and table is rebuilt in it
      var langs = [];
      for (c in Loc.languages())
        langs.push({
          title: (Loc.NAMES.exists(c) ? Loc.NAMES[c] : c),
          val: c,
          isSelected: (Loc.lang() == c),
        });
      addOptSelect(T('Language'), 'lang', langs, setLang);
      addOptSlider(T('Repeat delay'), game.config.repeatDelay, 0, 500, 10, 'int', 'ms',
        function (v) {
          game.config.set('repeatDelay', '' + Std.int(v), false);
        });
      addOptSlider(T('Map scale'), game.config.mapScale * 100, 10, 1000, 10, 'round', '%',
        function (v) {
          game.config.set('mapScale', '' + Const.round(v / 100.0), false);
          Const.TILE_SIZE = Std.int(Const.TILE_SIZE_CLEAN * game.config.mapScale);
          game.scene.updateCamera();
        });
      addOptSlider(T('Minimap scale'), game.config.minimapScale * 100, 60, 1000, 20, 'round', '%',
        function (v) {
          game.config.set('minimapScale', '' + Const.round(v / 100.0), false);
          game.ui.hud.minimap.update();
        });

      // title font selector
      // only the fonts the active language can render; the selection is the font actually shown
      var fontTitles = [];
      var allowed = Loc.fonts(true);
      var shown = Loc.shownFont(game.config.fontTitle, true);
      for (f in Config.fontsTitle)
        if (allowed == null ||
            allowed.indexOf(f) >= 0)
          fontTitles.push({ font: f, title: f, val: f, isSelected: (shown == f) });
      addOptSelect(T('Title font'), 'fontTitle', fontTitles, function (val) {
        game.config.set('fontTitle', val);
      });
      // text font selector
      var fonts = [];
      allowed = Loc.fonts(false);
      shown = Loc.shownFont(game.config.font, false);
      for (f in Config.fonts)
        if (allowed == null ||
            allowed.indexOf(f) >= 0)
          fonts.push({ font: f, title: f, val: f, isSelected: (shown == f) });
      addOptSelect(T('Text font'), 'font', fonts, function (val) {
        game.config.set('font', val);
      });
      addOptSlider(T('Font size'), game.config.fontSize, 8, 40, 1, 'int', '',
        function (v) {
          game.config.set('fontSize', '' + v, false);
        });
      // overall difficulty + inline PRESETS button
      addOptSelect(T('Overall difficulty'), 'difficulty', [
          { title: T('Unset'), val: '0', isSelected: (game.config.difficulty == 0) },
          { title: T('Easy'), val: '1', isSelected: (game.config.difficulty == 1) },
          { title: T('Normal'), val: '2', isSelected: (game.config.difficulty == 2) },
          { title: T('Hard'), val: '3', isSelected: (game.config.difficulty == 3) },
        ],
        function (val) { game.config.set('difficulty', val); },
        true);

      // ---- GAMEPLAY ----
      addCard(T('Gameplay'));
      addOptToggle(T('Skip tutorial') + ' <span class="evolution-tip opt-help" data-tip="' + T('Needs overall difficulty set') + '">?</span>',
        'skipTutorial', game.config.skipTutorial);
      addOptToggle(T('Enable fullscreen') + ' <span class="evolution-tip opt-help" data-tip="' + T('Applies on next launch') + '">?</span>',
        'fullscreen', game.config.fullscreen);
      addOptToggle(T('Enable AI-generated artwork'), 'aiArtEnabled', game.config.aiArtEnabled);

      // ---- ADVANCED ----
      addCard(T('Advanced'));
      addOptSlider(T('Log lines in HUD'), game.config.hudLogLines, 1, 10, 1, 'int', '',
        function (v) {
          game.config.set('hudLogLines', '' + Std.int(v), false);
          game.hudMessageList.clear();
        });
      addOptToggle(T('Laptop movement keys (uiojklm,.)'), 'laptopKeyboard', game.config.laptopKeyboard);
      addOptToggle(T('Extended gameplay information'), 'extendedInfo', game.config.extendedInfo);
      addOptToggle(T('Shift-click/number repeat action'), 'shiftLongActions', game.config.shiftLongActions);
      addOptToggle(T('Show mouse cursor on map'), 'mouseEnabled', game.config.mouseEnabled);

      finishCard();
      // start with only the first MAX_OPEN cards expanded
      for (i in 0...cards.length)
        if (i >= MAX_OPEN)
          setCollapsed(cards[i], true);

      addWinClose(function (e) {
        game.scene.sounds.play('click-menu');
        game.scene.sounds.play('window-close');
        game.config.save(false);
        game.ui.state = UISTATE_MAINMENU;
      });
    }

// confirm a language change, then save it and reload into it (an ongoing game is autosaved where it can be)
  function setLang(val: String)
    {
      var params: _YesNoParams = {
        text: T('Switch the language to {lang}?', {
          lang: (Loc.NAMES.exists(val) ? Loc.NAMES[val] : val),
        }),
        // no autosave in chat or a mission area: say so instead of promising one
        sub: (game.isStarted &&
          game.state == GAMESTATE_RUNNING &&
          !game.canAutosave() ?
          T('The game reloads; progress since the last save is lost.') :
          T('The game reloads; a game in progress is autosaved first.')),
        back: UISTATE_OPTIONS,
        func: function(yes: Bool) {
          if (!yes)
            {
              var sel: SelectElement = cast Browser.document.getElementById('option-lang');
              sel.value = Loc.lang();
              return;
            }
          game.config.set('lang', val);
          game.config.save(false);
          Loc.reload();
        }
      };
      // opened directly: ui.event() only queues it, and the queue waits for the Options window to close
      game.ui.getComponent(UISTATE_YESNO).setParams(params);
      game.scene.sounds.play('window-open');
      game.ui.state = UISTATE_YESNO;
    }

// finalize the previous card's row count
  function finishCard()
    {
      if (cardCount != null)
        cardCount.innerHTML = (cardRows < 10 ? '0' : '') + cardRows;
    }

// start a new instrument card (section)
  function addCard(label: String)
    {
      finishCard();
      cardRows = 0;
      var idx = cards.length;
      var card = Browser.document.createDivElement();
      card.className = 'win-card';
      card.style.animationDelay = (0.04 * (idx + 1)) + 's';
      var hd = Browser.document.createDivElement();
      hd.className = 'win-card-hd';
      hd.innerHTML = '<svg class="options-caret" viewBox="0 0 10 10" aria-hidden="true"><path d="M2 1.5 L8 5 L2 8.5 Z" fill="currentColor"/></svg>' +
        '<span class="win-cname">' + label + '</span><span class="win-count">00</span>';
      cardCount = cast hd.querySelector('.win-count');
      var wrap = Browser.document.createDivElement();
      wrap.className = 'win-card-wrap';
      cardBody = Browser.document.createDivElement();
      cardBody.className = 'win-card-bd';
      wrap.appendChild(cardBody);
      var rec: _OptCardUI = { card: card, wrap: wrap };
      cards.push(rec);
      hd.onclick = function (e) {
        game.scene.sounds.play('click-submenu');
        var opening = card.classList.contains('collapsed');
        // enforce max-open: close the open card farthest (by index) from this one
        if (opening)
          {
            var open = [];
            for (c in cards)
              if (!c.card.classList.contains('collapsed'))
                open.push(c);
            if (open.length >= MAX_OPEN)
              {
                var far = open[0];
                for (c in open)
                  if (Math.abs(cards.indexOf(c) - idx) > Math.abs(cards.indexOf(far) - idx))
                    far = c;
                setCollapsed(far, true);
              }
          }
        setCollapsed(rec, !opening);
      };
      card.appendChild(hd);
      card.appendChild(wrap);
      body.appendChild(card);
    }

  function setCollapsed(rec: _OptCardUI, val: Bool)
    {
      rec.card.classList.toggle('collapsed', val);
      rec.wrap.classList.toggle('collapsed', val);
    }

// build a setting row; returns its control container
  function addRow(labelHtml: String): DivElement
    {
      cardRows++;
      var row = Browser.document.createDivElement();
      row.className = 'options-row';
      var label = Browser.document.createDivElement();
      label.className = 'options-label';
      label.innerHTML = labelHtml;
      row.appendChild(label);
      var ctl = Browser.document.createDivElement();
      ctl.className = 'options-ctl';
      row.appendChild(ctl);
      cardBody.appendChild(row);
      return ctl;
    }

// slider row with a recessed LED value readout
  function addOptSlider(label: String, value: Float, min: Float, max: Float,
      step: Float, roundType: String, post: String, set: Float -> Void)
    {
      var ctl = addRow(label);
      var slider: InputElement = Browser.document.createInputElement();
      slider.className = 'options-slider';
      slider.type = 'range';
      slider.min = '' + min;
      slider.max = '' + max;
      slider.step = '' + step;
      slider.value = '' + value;
      var val = Browser.document.createSpanElement();
      val.className = 'options-val';
      var upd = function() {
        var v = slider.valueAsNumber;
        val.innerHTML = fmtValue(v, roundType) + post;
        slider.style.setProperty('--fill', ((v - min) / (max - min) * 100) + '%');
      };
      slider.oninput = function (e) {
        upd();
        set(slider.valueAsNumber);
      };
      upd();
      ctl.appendChild(slider);
      ctl.appendChild(val);
    }

// toggle switch row (replaces the offset-checkbox). optional onSet runs after the
// config write, for toggles that need to act immediately (e.g. start the FPS meter)
  function addOptToggle(label: String, id: String, value: Bool, ?onSet: Bool -> Void)
    {
      var ctl = addRow(label);
      var sw = Browser.document.createDivElement();
      sw.id = 'option-' + id;
      sw.className = 'win-switch' + (value ? ' on' : '');
      sw.onclick = function (e) {
        var on = !sw.classList.contains('on');
        sw.classList.toggle('on', on);
        game.config.set(id, (on ? '1' : '0'), true);
        if (onSet != null)
          onSet(on);
      };
      ctl.appendChild(sw);
    }

// segmented radio row: one lit button per int value. onSet gets the picked value
  function addOptRadio(label: String, values: Array<Int>, selected: Int, onSet: Int -> Void)
    {
      var ctl = addRow(label);
      var seg = Browser.document.createDivElement();
      seg.className = 'options-seg';
      var btns: Array<DivElement> = [];
      for (v in values)
        {
          var b = Browser.document.createDivElement();
          b.className = 'options-seg-btn' + (v == selected ? ' on' : '');
          b.innerHTML = '' + v;
          b.onclick = function (e) {
            for (x in btns)
              x.classList.remove('on');
            b.classList.add('on');
            onSet(v);
          };
          btns.push(b);
          seg.appendChild(b);
        }
      ctl.appendChild(seg);
    }

// select row (styled native); presets adds the inline PRESETS button (difficulty)
  function addOptSelect(label: String, id: String,
      options: Array<{ ?font: String, title: String, val: String, isSelected: Bool }>,
      set: String -> Void, ?presets: Bool = false)
    {
      var ctl = addRow(label);
      var wrap = Browser.document.createDivElement();
      wrap.className = 'options-selwrap';
      var sel: SelectElement = Browser.document.createSelectElement();
      sel.id = 'option-' + id;
      sel.className = 'options-select';
      for (info in options)
        {
          var op: OptionElement = Browser.document.createOptionElement();
          if (info.font != null)
            op.style.fontFamily = info.font;
          op.label = info.title;
          op.text = info.title;
          op.value = info.val;
          if (info.isSelected)
            op.selected = true;
          sel.appendChild(op);
        }
      sel.onchange = function (e) {
        set(sel.value);
      };
      wrap.appendChild(sel);
      ctl.appendChild(wrap);
      if (presets)
        {
          var pb = Browser.document.createDivElement();
          pb.className = 'options-presets';
          pb.innerHTML = T('Presets');
          pb.onclick = function (e) {
            game.scene.sounds.play('click-menu');
            game.scene.sounds.play('window-close');
            game.ui.closeWindow();
            game.config.save(false);
            game.ui.state = UISTATE_PRESETS;
          }
          ctl.appendChild(pb);
        }
    }

// format a slider value for the readout
  function fmtValue(v: Float, t: String): String
    {
      if (t == 'int')
        return '' + Std.int(v);
      else if (t == 'round')
        return '' + Const.round(v);
      return '' + v;
    }

// save config on Enter/Escape before the window closes
  public override function handleKey(key: String, code: String, altKey: Bool, ctrlKey: Bool): Bool
    {
      if (key == 'Enter' ||
          key == 'NumpadEnter' ||
          code == 'Escape')
        game.config.save(false);
      return false;
    }

  override function hide(?skipAnimation: Bool = false)
    {
      animatedHide();
    }

// rebuild difficulty select options (adds custom presets)
  override function update()
    {
      var options = [
        { title: T('Unset'), val: '0' },
        { title: T('Easy'), val: '1' },
        { title: T('Normal'), val: '2' },
        { title: T('Hard'), val: '3' },
      ];
      for (idx => info in game.profile.object.difficultyPresets)
        options.push({ title: info.name, val: '' + (- idx - 1) });

      var el = Browser.document.getElementById('option-difficulty');
      if (el == null)
        return;
      el.innerHTML = '';
      for (info in options)
        {
          var op: OptionElement = Browser.document.createOptionElement();
          op.className = 'select-element';
          op.label = info.title;
          op.text = info.title;
          if (game.config.difficulty == Std.parseInt(info.val))
            op.selected = true;
          op.value = info.val;
          el.appendChild(op);
        }
    }
}

typedef _OptCardUI = {
  card: DivElement,
  wrap: DivElement,
}
