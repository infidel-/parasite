// console tab-completion + redis-style inline hints
package console;

import l10n.Loc;
import mods.ModRegistry;
import game.AreaGame;

// one grammar node: either a literal token (lit) or a value slot (slot).
// next = alternatives for the following token position.
typedef CompNode =
{
  ?lit: String,                    // literal keyword token
  ?slot: String,                   // value-slot placeholder display (e.g. "[index]")
  ?values: Void -> Array<String>,  // candidate provider for completing this slot
  ?next: Array<CompNode>,          // following-position alternatives
}

// result of a completion attempt
typedef CompResult =
{
  value: String,         // new input text (unchanged if nothing to complete)
  list: Array<String>,   // candidate list to display when ambiguous (empty otherwise)
}

class ConsoleCompletion
{
  var console: Console;
  var root: CompNode;

// builds the command grammar tree
// builds the autocomplete hint tree (rootChildren); keep in sync with the
// actual commands dispatched in Console.run / Debug.run
  public function new(c: Console)
    {
      console = c;
      // value providers pulling live entry/name lists
      var effect = function() return console.giveConsole.names('effect');
      var item = function() return console.giveConsole.names('item');
      var organ = function() return console.giveConsole.names('organ');
      var skill = function() return console.giveConsole.names('skill');
      var trait = function() return console.giveConsole.names('trait');
      var improv = function() return console.giveConsole.names('evolution');
      var modIDs = function()
        {
          var out = [];
          for (m in ModRegistry.all)
            out.push(m.id);
          return out;
        };
      var goalIDs = function()
        {
          var out = [];
          for (g in const.Goals.map.keys())
            out.push(Goal.displayID(g));
          return out;
        };
      // only the player's current (active) goals — the completable set
      var currentGoalIDs = function()
        {
          var out = [];
          for (g in console.game.goals.iteratorCurrent())
            out.push(Goal.displayID(g));
          return out;
        };
      // settable game variable names for `set <var>` (canonical, no short aliases)
      var setVars = function() return [
        'area.alertness',
        'host.energy', 'host.maxEnergy', 'host.health', 'host.maxHealth',
        'group.intel', 'group.knownCount', 'group.priority',
        'player.habitats', 'player.health', 'player.godmode', 'player.invisible', 'player.los',
        'team.distance', 'team.level', 'team.size', 'team.timeout', 'team.timer',
      ];

      var debugSubs: Array<CompNode> = [
        { lit: 'renderstats' },
        { lit: 'ai' },
        { lit: 'sound' },
        { lit: 'colors' },
      ];
      if (Const.isDebug)
        {
          debugSubs.push({ lit: 'difficulty', next: [
            { slot: '<key>', values: function() return [ 'all' ].concat([for (k in ui.Difficulty.choices.keys()) k]) } ] });
          debugSubs.push({ lit: 'alert' });
          debugSubs.push({ lit: 'demo' });
          debugSubs.push({ lit: 'leave' });
          debugSubs.push({ lit: 'throw' });
        }

      var rootChildren: Array<CompNode> = [
        { lit: 'debug', next: debugSubs },
        { lit: 'mods', next: [
          { lit: 'list' },
          { lit: 'enable', next: [ { slot: '<id>', values: modIDs } ] },
          { lit: 'disable', next: [ { slot: '<id>', values: modIDs } ] },
          { lit: 'errors' },
          { lit: 'rescan' },
          { lit: 'savedata', next: [ { slot: '<id>', values: modIDs } ] },
        ] },
        // perf profiler toggles (available in release too)
        { lit: 'perf', next: [
          { lit: 'turn' },
          { lit: 'street' },
          { lit: 'hole' },
        ] },
      ];
      if (Const.isDebug)
        {
          rootChildren.push({ lit: 'area', next: [
            { lit: 'regen' },
            { lit: 'room' },
          ] });
          rootChildren.push({ lit: 'bot', next: [
            { lit: 'run', next: [ { slot: '[steps]', next: [ { slot: '[random|goal]', values: function() return [ 'random', 'goal' ] } ] } ] },
            { lit: 'step' },
            { lit: 'stop' },
            { lit: 'check' },
            { lit: 'seed', next: [ { slot: '[n]' } ] },
          ] });
          rootChildren.push({ lit: 'give', next: [
            { lit: 'effect', next: [ { slot: '[effect]', values: effect } ] },
            { lit: 'item', next: [ { slot: '[item]', values: item } ] },
            { lit: 'organ', next: [ { slot: '[organ]', values: organ } ] },
            { lit: 'skill', next: [ { slot: '[skill]', values: skill, next: [ { slot: '[amount]' } ] } ] },
            { lit: 'trait', next: [ { slot: '[trait]', values: trait } ] },
            { lit: 'evolution', next: [ { slot: '[name]', values: improv, next: [ { slot: '[level]' } ] } ] },
          ] });
          rootChildren.push({ lit: 'set', next: [
            { slot: '<var>', values: setVars, next: [ { slot: '<value>' } ] },
          ] });
          rootChildren.push({ lit: 'spa', next: [
            { slot: '[ai type]', values: function() return AreaGame.allAITypes() },
          ] });
          rootChildren.push({ lit: 'spc', next: [
            { slot: '[job type]', values: function() return console.game.jobs.getCivilianJobTypesList() },
          ] });
          rootChildren.push({ lit: 'go', next: [
            { lit: 'area', next: [ { slot: '[x]', next: [ { slot: '[y]' } ] } ] },
            // the kinds actually on the CURRENT map, so the list is never a menu of things that are
            // not there — see console.GoBlock, which caches per area because this runs per hint
            { lit: 'block', next: [
              { slot: '[kind]', values: function() return GoBlock.kinds(console.game) } ] },
            // the kinds of looping sound source on the CURRENT map, from the 3D view's registry
            { lit: 'sound', next: [
              { slot: '[kind]', values: function() return render.SoundSources.kinds() } ] },
            { lit: 'event', next: [ { slot: '[index]' } ] },
            { lit: 'xy', next: [ { slot: '[x]', next: [ { slot: '[y]' } ] } ] },
          ] });
          rootChildren.push({ lit: 'goal', next: [
            { lit: 'complete', next: [ { slot: '<id>', values: currentGoalIDs } ] },
            { lit: 'receive', next: [ { slot: '<id>', values: goalIDs } ] },
          ] });
          rootChildren.push({ lit: 'learn', next: [
            { lit: 'clues' },
            { lit: 'event', next: [ { slot: '[index]' } ] },
            { lit: 'improvement', next: [
              { slot: '<name>', values: function() return [ 'all' ].concat(improv()), next: [ { slot: '<level>' } ] } ] },
            { lit: 'npcs', next: [ { slot: '[count]' } ] },
            { lit: 'region' },
            { lit: 'timeline' },
          ] });
          // loc - language switch / pseudo-localization / untranslated strings
          rootChildren.push({ lit: 'loc', next: [
            { lit: 'missing' },
            { lit: 'pseudo' },
            { slot: '[code]', values: function() return Loc.languages() },
          ] });
          rootChildren.push({ lit: 'info', next: [
            { lit: 'improvements' },
            { lit: 'timeline' },
          ] });
          // habitat object builders — only the primary name goes in, the hab alias routes in the handler
          rootChildren.push({ lit: 'habitat', next: [
            { lit: 'all', next: [ { slot: '[level]' } ] },
            { lit: 'biomineral', next: [ { slot: '[level]' } ] },
            { lit: 'assimilation', next: [ { slot: '[level]' } ] },
            { lit: 'preservator', next: [ { slot: '[level]' } ] },
            { lit: 'watcher', next: [ { slot: '[level]' } ] },
            { lit: 'clear' },
          ] });
          // cult sub-commands (shared by the cu/cult aliases)
          // the rival names as literals, so the hint lists them
          var rivalNames = function(): Array<CompNode> return [
            for (id in const.CultConst.infos.keys()) { lit: id } ];
          var stages: Array<CompNode> = [];
          for (s in CultStage.list)
            stages.push(s.id == 'level2-rival' || s.id == 'level2-rival-attack' ?
              { lit: s.id, next: rivalNames() } : { lit: s.id });
          var cultSubs: Array<CompNode> = [
            { lit: 'stage', next: stages },
            { lit: 'start' },
            { lit: 'members' },
            { lit: 'gr' },
            { lit: 'br', next: [ { slot: '[amount]' } ] },
            { lit: 'def', next: [ { slot: '[cultID]' } ] },
            { lit: 'tdef' },
            { lit: 't' },
            { lit: 'u1' },
            { lit: 'r', next: [ { slot: '[power]' } ] },
            { lit: 'po', next: [ { slot: '[power]', next: [ { slot: '[idx]' } ] } ] },
            { lit: 'meta', next: [ { slot: '[phase]' } ] },
            { lit: 'occasio' },
          ];
          rootChildren.push({ lit: 'cult', next: cultSubs });
          rootChildren.push({ lit: 'cu', next: cultSubs });
          // finish <lose|alien|cult> - show game-over window
          rootChildren.push({ lit: 'finish', next: [
            { lit: 'lose' },
            { lit: 'alien' },
            { lit: 'cult' },
          ] });
        }

      root = { next: rootChildren };
    }

// splits input into non-empty tokens
  function tokens(text: String): Array<String>
    {
      var out = [];
      for (p in text.split(' '))
        if (p != '')
          out.push(p);
      return out;
    }

// descends the grammar by consuming the given tokens; null if no path matches
  function walk(toks: Array<String>): CompNode
    {
      var cur = root;
      for (t in toks)
        {
          var nextNode = matchChild(cur, t);
          if (nextNode == null)
            return null;
          cur = nextNode;
        }
      return cur;
    }

// finds the child matching a token: exact literal, else a value slot (consumes any value)
  function matchChild(node: CompNode, t: String): CompNode
    {
      if (node.next == null)
        return null;
      for (c in node.next)
        if (c.lit == t)
          return c;
      for (c in node.next)
        if (c.slot != null)
          return c;
      return null;
    }

// collects completion candidates available at a node's next position
  function candidates(node: CompNode): Array<String>
    {
      var out = [];
      if (node.next == null)
        return out;
      for (c in node.next)
        {
          if (c.lit != null)
            out.push(c.lit);
          else if (c.slot != null && c.values != null)
            for (v in c.values())
              out.push(v);
        }
      return out;
    }

// builds the remaining-argument template string for a node's next position
  function template(node: CompNode): String
    {
      if (node.next == null || node.next.length == 0)
        return '';
      var lits = [];
      var slotKid: CompNode = null;
      for (c in node.next)
        if (c.lit != null)
          lits.push(c.lit);
        else
          slotKid = c;
      // alternatives of literal keywords: list them and stop
      if (lits.length > 0)
        return '[' + lits.join('|') + ']';
      // value slot: show its placeholder, then recurse for further slots
      if (slotKid != null)
        {
          var rest = template(slotKid);
          return rest == '' ? slotKid.slot : slotKid.slot + ' ' + rest;
        }
      return '';
    }

// computes the longest common prefix of a candidate list
  function commonPrefix(list: Array<String>): String
    {
      if (list.length == 0)
        return '';
      var prefix = list[0];
      for (i in 1...list.length)
        {
          var s = list[i];
          var n = 0;
          while (n < prefix.length
            && n < s.length
            && prefix.charAt(n) == s.charAt(n))
            n++;
          prefix = prefix.substr(0, n);
          if (prefix == '')
            break;
        }
      return prefix;
    }

// returns the gray inline hint (remaining argument template) for the current input
  public function hint(text: String): String
    {
      var toks = tokens(text);
      var node = walk(toks);
      if (node == null)
        return '';
      var tmpl = template(node);
      if (tmpl == '')
        return '';
      var endsWithSpace = (text.length > 0 && text.charAt(text.length - 1) == ' ');
      var lead = (endsWithSpace || text == '') ? '' : ' ';
      return lead + tmpl;
    }

// completes the token under the cursor: fills longest common prefix,
// returns ambiguous candidates for display
  public function complete(text: String): CompResult
    {
      var toks = tokens(text);
      var endsWithSpace = (text.length > 0 && text.charAt(text.length - 1) == ' ');
      // index/prefix of the token being edited
      var prefix = endsWithSpace || toks.length == 0 ? '' : toks[toks.length - 1];
      var preceding = (endsWithSpace || toks.length == 0) ? toks : toks.slice(0, toks.length - 1);
      var node = walk(preceding);
      if (node == null)
        return { value: text, list: [] };
      var cands = [];
      for (c in candidates(node))
        if (StringTools.startsWith(c, prefix))
          cands.push(c);
      if (cands.length == 0)
        return { value: text, list: [] };
      var common = commonPrefix(cands);
      var newToken = common.length > prefix.length ? common : prefix;
      var base = preceding.join(' ');
      var newText = (base == '' ? '' : base + ' ') + newToken;
      // unique match: append a trailing space so the next slot can be typed
      if (cands.length == 1)
        newText += ' ';
      return { value: newText, list: cands.length > 1 ? cands : [] };
    }
}
