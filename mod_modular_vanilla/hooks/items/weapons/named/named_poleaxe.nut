::ModularVanilla.MH.hook("scripts/items/weapons/named/named_poleaxe", function(q) {
	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/570431182094877691/
	// In vanilla it calls this.weapon.onEquip. We fix that by calling this.named_weapon.onEquip.
	// Other than that this is a copy of the vanilla function.
	q.onEquip = @() { function onEquip()
	{
		this.named_weapon.onEquip();
		local strike = ::new("scripts/skills/actives/assault_skill");
		this.addSkill(strike);
		local skillToAdd = ::new("scripts/skills/actives/smite_skill");
		skillToAdd.m.Icon = "skills/active_241.png";
		skillToAdd.m.IconDisabled = "skills/active_241_sw.png";
		skillToAdd.m.Overlay = "active_241";
		skillToAdd.m.IsPolearm = true;
		skillToAdd.m.DirectDamageMult = 0.4;
		this.addSkill(skillToAdd);
		local skillToAdd = ::new("scripts/skills/actives/split_shield");
		skillToAdd.setFatigueCost(skillToAdd.getFatigueCostRaw() + 5);
		this.addSkill(skillToAdd);
	}}.onEquip;
});
