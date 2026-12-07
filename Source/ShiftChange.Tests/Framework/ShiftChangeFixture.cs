using DevTools.Testing;

namespace ShiftChange.Tests
{
    /// <summary>
    /// What every fixture in this assembly allows: lines other mods log by themselves on a full
    /// list, which land in whichever test is running. Each passes only with that mod's own code
    /// on its stack, so the same text from this mod still fails. How a scenario runs:
    /// <see cref="FeatureFixture"/>.
    /// </summary>
    [WarningsAllowedFrom(ShiftChangeFixture.MeleeAnimationFrame, ShiftChangeFixture.MeleeAnimationLine)]
    [WarningsAllowedFrom(ShiftChangeFixture.MapPreviewFrame, ShiftChangeFixture.MapPreviewRandomness)]
    [WarningsAllowedFrom(ShiftChangeFixture.ImmersiveFilterFrame, ShiftChangeFixture.EngineStub)]
    [ErrorsAllowedFrom(ShiftChangeFixture.EngineCallFrame, ShiftChangeFixture.ImmersiveFilterNoWorld)]
    [WarningsAllowedFrom(ShiftChangeFixture.MemeTraitFrame, ShiftChangeFixture.TraitAlreadyHeld)]
    [WarningsAllowedFrom(ShiftChangeFixture.MvcfRemoveVerbFrame, ShiftChangeFixture.MvcfVerbNotFound)]
    [ErrorsAllowedFrom(ShiftChangeFixture.DeityNameFrame, ShiftChangeFixture.NoNewName)]
    internal abstract class ShiftChangeFixture
    {
        /// <summary>
        /// Melee Animation's late-load checks, which land in the first test: other mods' patches
        /// on the methods it patches, and weapons with no tweak data of its own.
        /// </summary>
        internal const string MeleeAnimationFrame =
            @"AM\.Core\.(LogPotentialConflicts|LoadAllTweakData)\(";

        /// <summary>Any warning with Melee Animation's tag, which it puts in colour.</summary>
        internal const string MeleeAnimationLine = @"^(<color=#\w+>)?\[MeleeAnim\]";

        /// <summary>Map Preview's check of each map component as a test's map is built.</summary>
        internal const string MapPreviewFrame =
            @"MapPreview\.Patches\.Patch_Verse_Map\.FillComponents_CheckRand";

        /// <summary>Its note that another mod's map component draws random numbers.</summary>
        internal const string MapPreviewRandomness =
            @"^\[Map Preview v[\d.]+\] Detected RNG usage in constructor of map component ";

        /// <summary>Immersive Filter's set-up of its screen filter on the first map.</summary>
        internal const string ImmersiveFilterFrame =
            @"Og_ImmersiveFilter\.OgImmersiveFilter\.(Start|EnsureFilterBuffer)\(";

        /// <summary>The engine's warning for a Unity call it leaves unimplemented.</summary>
        internal const string EngineStub =
            @"^\w+ \([^()]*\): Stub! You may not get expected results!";

        /// <summary>
        /// The engine running a component's frame method, which logs what that method throws under
        /// the component's class name, its own trace in the message.
        /// </summary>
        internal const string EngineCallFrame =
            @"Waylith\.UnityCompat\.UnityWorld\.InvokeMessage\(";

        /// <summary>Immersive Filter's update reading the world view between games.</summary>
        internal const string ImmersiveFilterNoWorld =
            @"^\[Og_ImmersiveFilter\.OgImmersiveFilter\] LateUpdate threw: "
            + @"System\.NullReferenceException[\s\S]*RimWorld\.Planet\.WorldRendererUtility\.";

        /// <summary>
        /// VE Framework giving a new colonist the traits its ideoligion's memes require, as a test
        /// generates one, whatever traits the colonist already rolled.
        /// </summary>
        internal const string MemeTraitFrame =
            @"VEF\.Memes\.VanillaExpandedFramework_Pawn_IdeoTracker_SetIdeo_Patch\."
            + @"ForceTraitAndAbilities\(";

        /// <summary>The game's warning when a pawn is given a trait it has.</summary>
        internal const string TraitAlreadyHeld = @"^[^\n]* already has trait [\w-]+$";

        /// <summary>
        /// Multi Verb Combat Framework dropping a weapon's verbs as it leaves a hand, after the
        /// engine moves it into a container. When a stand settles a borrower who is off every
        /// map, it finds no such verb in its list and says so.
        /// </summary>
        internal const string MvcfRemoveVerbFrame = @"MVCF\.VerbManager\.RemoveVerb\(";

        /// <summary>Its note that the verb it was asked to drop is not in its list.</summary>
        internal const string MvcfVerbNotFound = @"^\[MVCF\] Not found: ";

        /// <summary>
        /// Ideology naming a deity as a world's ideoligions are made. On a full mod list the name
        /// generator sometimes finds no name its check accepts, and says so.
        /// </summary>
        internal const string DeityNameFrame = @"RimWorld\.IdeoFoundation_Deity\.FillDeity\(";

        /// <summary>The name generator's error when every name it tried was refused.</summary>
        internal const string NoNewName = @"^Could not get new name \(first rule pack: ";
    }
}
