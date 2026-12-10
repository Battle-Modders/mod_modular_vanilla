::ModularVanilla.MH.hook("scripts/ai/tactical/behaviors/ai_attack_default", function(q) {
	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/570431182094874419/
	// Vanilla adds the id `actives.poleaxe_attack` here which is wrong as the actual
	// id of the skill is `actives.assault`.
	q.m.PossibleSkills.push("actives.assault");
});
