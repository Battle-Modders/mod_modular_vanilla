::ModularVanilla.MH.hook("scripts/entity/tactical/enemies/direwolf_high", function (q) {
	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/480360879326741365/
	// Vanilla defines an XP value for this enemy in ::Const.Tactical.Actor.FrenziedDirewolf
	// but never uses it, so it pays the lower XP of the normal Direwolf, which is set in the parent class.
	q.create = @(__original) { function create()
	{
		__original();
		this.m.XP = ::Const.Tactical.Actor.FrenziedDirewolf.XP;
	}}.create;
});
