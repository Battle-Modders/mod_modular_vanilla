::ModularVanilla.MH.hook("scripts/items/weapons/named/named_estoc", function(q) {
	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/570431182094877691/
	// In vanilla it calls this.weapon.onEquip. We fix that by calling this.named_weapon.onEquip.
	// Other than that this is a copy of the vanilla function.
	q.onEquip = @() { function onEquip()
	{
		this.named_weapon.onEquip();
		this.addSkill(::new("scripts/skills/actives/estoc_stab_skill"));
		this.addSkill(::new("scripts/skills/actives/perforate_skill"));
		this.addSkill(::new("scripts/skills/actives/skewer_skill"));
	}}.onEquip;
});
