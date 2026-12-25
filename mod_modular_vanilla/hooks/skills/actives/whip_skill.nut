::ModularVanilla.MH.hook("scripts/skills/actives/whip_skill", function(q) {
	// Convert the vanilla method of "setting" certain fields to instead be incremental changes
	q.onAfterUpdate = @() { function onAfterUpdate( _properties )
	{
		if (_properties.IsSpecializedInCleavers)
		{
			this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
		}
	}}.onAfterUpdate;

	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/480360631586906122/
	// Vanilla only loads SoundsA and SoundsB here and doesn't call the base function,
	// so the base sound lists of the skill (e.g. SoundOnUse) are not loaded early.
	q.addResources = @(__original) { function addResources()
	{
		__original();
		this.skill.addResources();
	}}.addResources;
});
