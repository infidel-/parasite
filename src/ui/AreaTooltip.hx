// area inspect tooltip overlay for HUD (content + visibility; beam/placement in BeamTooltip).
// covers both things worth pointing at in an area: an AI, and an object. it was AI-only and named
// AITooltip for it, and the stylesheet moved with it — `#hud-inspect-info` / `.area-tip-*`, which is
// only safe because no mod's own css under examples/ references either name. NOT `#hud-area-info`:
// see the constructor, that id belongs to ui.RegionTooltip
package ui;

import l10n.Loc;
import ai.AI;
import ai.DefaultLogic;
import game.Game;
import objects.AreaObject;
import objects.base.BaseOrganObject;
import objects.base.RivalBaseOrganObject;

class AreaTooltip extends BeamTooltip
{
  public function new(g: Game, h: HUD)
    {
      // NOT 'hud-area-info' — ui.RegionTooltip has used that id since before this class was
      // renamed (its "area" is a tile on the world map, not the area we are standing in), and both
      // overlays live in the HUD container at once, so sharing it puts two nodes on one id
      super(g, h, 'hud-inspect-info', 'area-tip');
    }

// the 3D view drives the area hover tooltip itself (render.View.loop, through showBeam); with no
// view showing yet (the entry fade) there is nothing to point at
  public function update()
    {
      if (!game.scene.view3d.running)
        hide();
    }

// rebuild the shown AI tooltip once per turn: alertness and the vision helper change while the
// cursor rests on the same AI, and the per-frame driver only rebuilds on a target change
  public function refresh()
    {
      var h = game.scene.view3d.hover;
      if (!visible ||
          h == null ||
          h.ai == null ||
          h.ai.id != targetID)
        return;
      overlay.innerHTML = getTooltipText(h.ai);
    }

// beam target id for an object. NEGATED, because AI ids and object ids come from separate counters
// and BeamTooltip keys its re-animation on this alone — a collision would swallow the beam redraw
// when the cursor moved from an AI straight onto an object that happened to share its number
  public static inline function beamID(o: AreaObject): Int
    {
      return -o.id - 1;
    }

// get tooltip HTML for hovered AI (public: the 3D view's hover driver reuses it verbatim)
  public function getTooltipText(ai: AI): String
    {
      var buf = new StringBuf();
      // header: name + optional cultist mark
      buf.add('<div class="area-tip-head"><span class="area-tip-name">' +
        (ai.isNameKnown && ai.isHuman ? ai.getNameCapped() : Loc.form(ai.getTypeLocNoun(), 'Bare')) + '</span>');
      if (ai.isCultist)
        buf.add('<span class="area-tip-cultmark">' + Icon.cultist + '</span>');
      buf.add('</div>');

      // sub rows: cult affiliation, job
      if (ai.isCultist)
        buf.add('<div class="area-tip-sub">' + game.getCultByID(ai.cultID).Name() + '</div>');
      if (!ai.isIt() && ai.isJobKnown)
        buf.add('<div class="area-tip-row"><span class="area-tip-rk">' + T('job') + '</span>' + Loc.form(ai.getJobLocNoun(), '') + '</div>');

      // attribute pills
      if (ai.isAttrsKnown)
        buf.add(attrPills(ai.strength, ai.constitution, ai.intellect, ai.psyche));

      // active effects (body window style, always shown)
      var effects = [];
      for (effect in ai.effects)
        if (!effect.isHidden)
          effects.push(effect);
      if (effects.length > 0)
        {
          effects.sort(function(a, b) {
            return (a.name < b.name ? -1 : (a.name > b.name ? 1 : 0));
          });
          buf.add('<div class="area-tip-effects">');
          for (effect in effects)
            buf.add('<div class="body-eff-row">' + UISvg.bodyEffect() + ' ' + Loc.tr(effect.name) +
              (effect.isTimer ? '<span class="body-eff-t">' +
                UISvg.clockSmall('body-ico body-ico-time') + effect.points + '</span>' : '') +
              '</div>');
          buf.add('</div>');
        }

      if (game.config.extendedInfo)
        addVisionBlock(buf, ai);
      if (Const.isDebug)
        addDebugBlock(buf, ai);
      return buf.toString();
    }

// append the extended-info breakdown of how fast this AI grows suspicious of the player.
// only for the states and logic that run DefaultLogic.visionIdle
  function addVisionBlock(buf: StringBuf, ai: AI)
    {
      if ((ai.state != AI_STATE_IDLE &&
           ai.state != AI_STATE_MOVE_TARGET &&
           ai.state != AI_STATE_INVESTIGATE) ||
          ai.isCustos ||
          ai.isPlayerCultist())
        return;
      function row(k: String, v: String)
        buf.add('<tr><td>' + k + '</td><td>' + v + '</td></tr>');
      function signed(n: Int): String
        return (n >= 0 ? '+' : '') + n;
      buf.add('<div class="area-tip-row"><span class="area-tip-rk">' + T('notice') + '</span>');

      // not noticing at all
      if (ai.isAgreeable())
        {
          buf.add(Const.smallgray(T('ignores you')) + '</div>');
          return;
        }
      var v = DefaultLogic.playerVisibility(ai);
      if (!v.sees)
        {
          buf.add(Const.smallgray(game.player.invisibleToAI() ?
            T('you are hidden') : T('does not see you')) + '</div>');
          return;
        }

      // name -> number table: multiplier x distance factor, flat bonuses, total per turn
      buf.add('</div><table class="tip-table area-tip-vision small">');
      row(T('base'), '' + v.base);
      // tr: distance to the player in cells
      row(T('dist {n}', { n: v.distance }), '&times;' + v.distMul);
      if (v.military)
        row(T('outsider'), '&times;' + DefaultLogic.MILITARY_SUSPICION);
      if (v.cover != 0)
        row(T('cover'), signed(v.cover));
      if (v.weapon != 0)
        row(T('large weapon'), signed(v.weapon));
      row(T('per turn'), signed(v.total));
      buf.add('</table>');
    }

// get tooltip HTML for a hovered object (public: the 3D view's hover driver reuses it verbatim).
// getName() already answers 'unknown object' until the type is learned and already appends the
// level for a habitat organ, so the header needs no knowledge check of its own
  public function getObjectText(o: AreaObject): String
    {
      var buf = new StringBuf();
      buf.add('<div class="area-tip-head"><span class="area-tip-name">' +
        Const.capitalize(o.getDisplayName()) + '</span></div>');

      // whatever the object wants to say about itself, but only once the player knows what it is
      if (o.known())
        for (row in o.getTooltipRows())
          buf.add('<div class="area-tip-row"><span class="area-tip-rk">' + row.name + '</span>' +
            row.value + '</div>');

      if (Const.isDebug)
        addObjectDebugBlock(buf, o);
      return buf.toString();
    }

// build the STR/CON/INT/PSY pill row
  function attrPills(str: Int, con: Int, int: Int, psy: Int): String
    {
      return '<div class="area-tip-attrs">' +
        // tr: three-letter abbreviations of strength, constitution, intellect, psyche
        '<span class="area-tip-attr">' + T('STR') + '<b>' + str + '</b></span>' +
        '<span class="area-tip-attr">' + T('CON') + '<b>' + con + '</b></span>' +
        '<span class="area-tip-attr">' + T('INT') + '<b>' + int + '</b></span>' +
        '<span class="area-tip-attr">' + T('PSY') + '<b>' + psy + '</b></span></div>';
    }

// append the debug detail block
  function addDebugBlock(buf: StringBuf, ai: AI)
    {
      buf.add('<div class="area-tip-debug">');
      if (!ai.isNameKnown)
        buf.add(Const.smalldebug('[debug] name: ' + ai.name.real) + '<br/>');
      if (!ai.isJobKnown)
        buf.add(Const.smalldebug('[debug] job: ' + ai.job) + '<br/>');
      buf.add(Const.smalldebug('[debug] state: ' + ai.state) + '<br/>');
      if (!ai.isAttrsKnown)
        {
          var attrs = '[debug] STR ' + ai.strength +
            ' CON ' + ai.constitution +
            ' INT ' + ai.intellect +
            ' PSY ' + ai.psyche;
          buf.add(Const.smalldebug(attrs) + '<br/>');
        }
      buf.add(Const.smalldebug('[debug] health ' + ai.health + '/' + ai.maxHealth) + '<br/>');
      buf.add(Const.smalldebug('[debug] id: ' + ai.id) + '<br/>');
      buf.add(Const.smalldebug('[debug] pos: (' + ai.x + ',' + ai.y + ')') + '<br/>');
      buf.add(Const.smalldebug('[debug] alertness: ' + ai.alertness) + '<br/>');
      addDebugListRow(buf, 'abilities', getAbilitiesText(ai));
      addDebugListRow(buf, 'hidden effects', getHiddenEffectsText(ai));
      addDebugListRow(buf, 'inventory', ai.inventory.toString());
      addDebugListRow(buf, 'skills', ai.skills.toString());
      addDebugListRow(buf, 'organs', ai.organs.toString());
      addDebugListRow(buf, 'traits', getTraitsText(ai));
      buf.add('</div>');
    }

// append the debug detail block for an object. the model key and the two tile flags are here
// because they are the three things about an object that are invisible on screen and wrong often
  function addObjectDebugBlock(buf: StringBuf, o: AreaObject)
    {
      buf.add('<div class="area-tip-debug">');
      buf.add(Const.smalldebug('[debug] id: ' + o.id) + '<br/>');
      buf.add(Const.smalldebug('[debug] type: ' + o.type) + '<br/>');
      buf.add(Const.smalldebug('[debug] model: ' + o.getModelKey()) + '<br/>');
      buf.add(Const.smalldebug('[debug] pos: (' + o.x + ',' + o.y + ')') + '<br/>');
      buf.add(Const.smalldebug('[debug] known: ' + o.known() +
        ' walk: ' + o.isWalkable() +
        ' see: ' + o.canSeeThrough()) + '<br/>');
      var health = structureHealth(o);
      if (health != null)
        buf.add(Const.smalldebug('[debug] health ' + health) + '<br/>');
      var linked = o.getLinkedAI();
      if (linked.length > 0)
        {
          var list = [];
          for (ai in linked)
            list.push(ai.id + '@' + ai.x + ',' + ai.y);
          addDebugListRow(buf, 'linked ai', list.join(', '));
        }
      buf.add('</div>');
    }

// structure life of a cult base or rival lair organ object as "health/max", null for anything else
  function structureHealth(o: AreaObject): String
    {
      if (Std.isOfType(o, RivalBaseOrganObject))
        {
          var organ = cast(o, RivalBaseOrganObject).getOrgan();
          return (organ == null ? 'no organ' :
            organ.health + '/' + organ.maxHealth + (organ.destroyed ? ' destroyed' : ''));
        }
      if (Std.isOfType(o, BaseOrganObject))
        {
          var organ = cast(o, BaseOrganObject).getOrgan();
          return (organ == null ? 'no organ' :
            organ.health + '/' + organ.maxHealth() + (organ.broken ? ' broken' : ''));
        }
      return null;
    }

// get abilities text for debug tooltip
  function getAbilitiesText(ai: AI): String
    {
      var list = [];
      for (ability in ai.abilities.iterator())
        {
          var s = '' + ability.id;
          if (ability.timeout > 0)
            s += ' [' + ability.timeout + ']';
          list.push(s);
        }
      return list.join(', ');
    }

// get hidden effects text for debug tooltip (visible ones show in the normal block)
  function getHiddenEffectsText(ai: AI): String
    {
      var list = [];
      for (effect in ai.effects)
        if (effect.isHidden)
          list.push(effect.type + ' pts:' + effect.points);
      return list.join(', ');
    }

// get traits text for debug tooltip
  function getTraitsText(ai: AI): String
    {
      var list = [];
      for (trait in ai.traits)
        list.push('' + trait);
      return list.join(', ');
    }

// add debug list row only when value is not empty
  inline function addDebugListRow(buf: StringBuf, name: String, value: String)
    {
      if (value == null || value == '')
        return;
      buf.add(Const.smalldebug('[debug] ' + name + ': ' + value) + '<br/>');
    }
}
