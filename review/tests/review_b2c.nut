// Batch 2, second part. Needs Modular Vanilla.
// 1. A3-3 again, but started by a click on the skill in the UI (JS) instead of a call from Squirrel.
// 2. G5-3: how often does a new campaign hand dead entities to MV_onWorldEntitySpawned? Another seed in every run.

local function fact( _text )
{
	::logInfo("[BBTEST] FACT " + _text);
}

// --- census of the new campaign, set up before it is generated

local census = { All = 0, Dead = 0, Scripts = {} };
::BBTest.Config.CampaignSettings.seed = "RV" + (::Math.floor(::Time.getRealTimeF() * 1000) % 100000);

local function later( _tag )
{
	census.All++;
	if (!_tag.Entity.isAlive())
	{
		census.Dead++;
		if (!(_tag.Script in census.Scripts))
			census.Scripts[_tag.Script] <- 0;
		census.Scripts[_tag.Script]++;
	}
}

foreach (name in ["spawnEntity", "spawnLocation"])
{
	local original = ::World[name];
	::World[name] <- function( ... )
	{
		local script = vargv[0];
		vargv.insert(0, this);
		local ret = original.acall(vargv);
		::Time.scheduleEvent(::TimeUnit.Real, 1, later, { Entity = ret, Script = script });
		return ret;
	};
}

::BBTest.add("G5-3 dead entities in a new campaign", function() {
	yield ::BBTest.waitMs(1000);
	local line = "";
	foreach (script, n in census.Scripts)
		line += " " + script + "=" + n;
	::logInfo("[BBTEST] NOTE G5-3: seed of the campaign " + ::World.Assets.getSeedString());
	fact("G5-3: seed " + ::BBTest.Config.CampaignSettings.seed + ": spawned " + census.All + ", dead when the event ran " + census.Dead + ":" + line);
}, { Phase = ::BBTest.Phase.World });

// --- the click

local function previewCostSkill( _attack, _cost )
{
	local s = ::new("scripts/skills/perks/perk_captain");
	s.m.ID = "effects.review_cost";
	s.m.IsHidden = true;
	s.m.IsSerialized = false;
	s.onAfterUpdate = function( _properties )
	{
		if (this.getContainer().getActor().isPreviewing())
			_attack.m.ActionPointCost = _cost;
	};
	return s;
}

local function record( _attack, _log )
{
	_attack.isAffordablePreview = function()
	{
		_log.push("query, cost " + this.getActionPointCost());
		return true;
	};
}

local function recordWindow( _bar, _log )
{
	_bar.MV_doCostsPreview = function()
	{
		_log.push("update sent");
		this.m.JSHandle.asyncCall("updateCostsPreview", this.m.ActiveEntityCostsPreview);
		_log.push("asyncCall returned");
	};
}

::BBTest.add("A3-3 preview after a click in the UI", function() {
	yield ::BBTest.waitUntil(function() {
		local a = ::BBTest.getActiveEntity();
		return a != null && a.isPlayerControlled() && !::Tactical.State.isInputLocked();
	}, 60000, "the turn of a bro");
	::getModSetting("mod_msu", "ExpandedSkillTooltips").set(true);
	local bro = ::BBTest.getActiveEntity();
	// the active bro may have no melee weapon, so give him a sword
	foreach (slot in [::Const.ItemSlot.Mainhand, ::Const.ItemSlot.Offhand])
	{
		local item = bro.getItems().getItemAtSlot(slot);
		if (item != null && item != -1)
			bro.getItems().unequip(item);
	}
	bro.getItems().equip(::new("scripts/items/weapons/arming_sword"));
	bro.setActionPoints(9);
	bro.setFatigue(0);
	bro.getSkills().update();
	local attack = bro.getSkills().getAttackOfOpportunity();
	local normal = attack.getActionPointCost();
	bro.getSkills().add(previewCostSkill(attack, 1));
	local log = [];
	record(attack, log);
	recordWindow(::Tactical.TurnSequenceBar.get(), log);	// the global is a WeakTableRef
	yield ::BBTest.waitMs(1000);
	log.clear();
	yield ::BBTest.evalJS("(function(){ var n = 0; $('.skill').each(function(){ var d = $(this).data('skill'); if (d && d.skillId == '" + attack.getID() + "' && n == 0) { n++; $(this).trigger('click'); } }); return n; })()");
	yield ::BBTest.waitMs(2000);
	local line = "";
	foreach (l in log)
		line += " | " + l;
	fact("A3-3: click in the UI, clicked " + ::BBTest.LastJSResult + ", selected " + ::Tactical.State.getSelectedSkillID() + ", normal cost " + normal + ", in the preview 1:" + line);

	::Tactical.State.cancelCurrentAction();
	yield ::BBTest.waitMs(1000);
	log.clear();
	::Tactical.State.setActionStateBySkillId(attack.getID());
	yield ::BBTest.waitMs(2000);
	line = "";
	foreach (l in log)
		line += " | " + l;
	fact("A3-3: selected from Squirrel:" + line);
	::Tactical.State.cancelCurrentAction();
	bro.getSkills().removeByID("effects.review_cost");
}, { Phase = ::BBTest.Phase.Tactical, FreshBattle = true });
