::ModularVanilla.MH.hook("scripts/entity/tactical/humans/desert_stalker", function (q) {
	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/480361159011121321/
	// Vanilla returns nothing here, while the same function of all other entities returns
	// whether the entity has become a miniboss.
	q.makeMiniboss = @(__original) { function makeMiniboss()
	{
		__original();
		return this.m.IsMiniboss;
	}}.makeMiniboss;
});
