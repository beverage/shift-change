using System.Collections;
using System.Collections.Generic;
using DevTools.Testing;
using RimWorld;
using Verse;
using static ShiftChange.Tests.SceneKit;

namespace ShiftChange.Tests
{
    /// <summary>
    /// A colonist changing at a stand and back, on the game's own clock (<see cref="GameClock"/>),
    /// through the real driver on the colonist's own job tracker.
    /// </summary>
    [TestFixture(TestType.Playing), ExecutionPriority(RunOrder.First - (int)CaseGroup.ChangingAtAStand)]
    internal class ChangingAtAStand : FeatureFixture
    {
        /// <summary>
        /// The driver builds a correct ledger and gives everything back, forced flags included:
        /// <c>Pawn_ApparelTracker.Notify_ApparelRemoved</c> clears the forced flag on every
        /// removal, so the driver captures it before and restores it on the way back.
        /// </summary>
        [Test]
        [TestDescription("a colonist changes into a stand's duster and back, "
                         + "and their forced parka comes back still forced")]
        internal IEnumerator IntoUniformAndBack()
        {
            return Staged(Body);

            IEnumerator Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                Apparel parka = Worn(scene.Colonist, "Apparel_Parka");
                if (!scenario.Check(parka != null, name + " wears a parka the duster displaces"))
                {
                    yield break;
                }
                // The player's choice, which a change must not downgrade to policy-managed.
                scene.Colonist.outfits.forcedHandler.SetForced(parka, forced: true);
                scenario.Note(name + "'s parka is forced, as a player sets it in the gear tab");

                yield return Swap(scene, scenario, name + " changes into the duster");
                scenario.Check(scene.Comp.Borrower == scene.Colonist, "the stand lends its duster to " + name);
                scenario.Check(CompShiftStand.OnShiftStandFor(scene.Colonist) == scene.Comp,
                            name + " is on shift at this stand");
                scenario.Check(parka.ParentHolder == scene.OutfitStand, "the parka hangs on the stand");
                scenario.Check(scene.Comp.StoredOwnerApparelForReading.Contains(parka),
                            "which keeps it for " + name);
                scenario.Check(scene.Comp.WasForcedWhenStored(parka), "and remembers it was forced");

                yield return Swap(scene, scenario, name + " changes back");
                scenario.Check(scene.Colonist.apparel.WornApparel.Contains(parka), "the parka is back on");
                scenario.Check(scene.Colonist.outfits.forcedHandler.IsForced(parka),
                            "still forced, as the player left it");
                scenario.Check(!scene.Comp.OnShift, "the stand is free again");
                scenario.Check(CompShiftStand.OnShiftStandFor(scene.Colonist) == null, name + " is off shift");
            }
        }

        [Test]
        [TestDescription("a colonist walks over to a stand to change, and walks back to it to change back")]
        internal IEnumerator WalksToTheStand()
        {
            return Staged(Body);

            IEnumerator Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                Apparel parka = Worn(scene.Colonist, "Apparel_Parka");
                IntVec3 across = new IntVec3(Pad.maxX - 1, 0, Pad.maxZ - 1);
                if (!scenario.Check(parka != null && across.Standable(Map),
                                 name + " wears a parka, and there is room to stand across the pad"))
                {
                    yield break;
                }

                MoveTo(scene.Colonist, across);
                scenario.Note(name + " stands " + Distance(scene, across) + " cells from the stand");
                yield return Swap(scene, scenario, name + " walks over and changes into the duster");
                scenario.Check(scene.Colonist.Position == scene.OutfitStand.InteractionCell, name + " is at the stand");
                scenario.Check(parka.ParentHolder == scene.OutfitStand, "the parka hangs on the stand");

                MoveTo(scene.Colonist, across);
                yield return Swap(scene, scenario, name + " walks back and changes out of it");
                scenario.Check(scene.Colonist.apparel.WornApparel.Contains(parka), "the parka is back on");
                scenario.Check(scene.OutfitStand.HeldItems.Count == 1
                            && scene.OutfitStand.HeldItems[0].def.defName == "Apparel_Duster",
                            "and the duster is back on the stand");
            }
        }

        /// <summary>
        /// The change follows what the stand holds on arrival, not what it held as they set out.
        /// The colonist's tuque comes off only for the stand's hat, so with the hat gone it has to
        /// stay on; the duster goes on either way. The same walk with the hat left alone takes the
        /// tuque off (the control). Neither hat covers torso or legs, so the decency guard, which
        /// would hold back a shirt or trousers, has no say.
        /// </summary>
        [Test]
        [TestDescription("a hat taken off the stand while a colonist walks over leaves their own hat on")]
        internal IEnumerator AHatGoneFromTheStandLeavesTheirOwnOn()
        {
            return Staged(Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                if (!HatsAndAWalk(scene, scenario, out Apparel tuque, out IntVec3 across))
                {
                    return;
                }
                Building_OutfitStand stand = scene.OutfitStand;
                scenario.Check(StockOne(stand, "Apparel_CowboyHat"), "a cowboy hat goes on the stand with the duster");

                scenario.Check(SwapNow(scenario, scene), name + " walks over and changes");
                scenario.Check(Worn(scene.Colonist, "Apparel_CowboyHat") != null && tuque.ParentHolder == stand,
                            "into the cowboy hat, with the tuque left on the stand");
                scenario.Check(SwapNow(scenario, scene), name + " changes back");
                scenario.Check(Worn(scene.Colonist, "Apparel_Tuque") == tuque, "into the tuque");

                MoveTo(scene.Colonist, across);
                scenario.Note(name + " stands across the pad again");
                scenario.Check(SwapNow(scenario, scene, onTheWay: () => TakeOff(stand, "Apparel_CowboyHat")),
                            name + " walks over and changes, and the cowboy hat is taken off the stand on the way");
                scenario.Check(Worn(scene.Colonist, "Apparel_Duster") != null, "the duster goes on");
                scenario.Check(Worn(scene.Colonist, "Apparel_Tuque") == tuque,
                            "and the tuque stays on, with no hat to take its place");
                scenario.Check(scene.Comp.StoredOwnerApparelForReading.Count == 1,
                            "so the stand keeps only the parka for " + name);
            }
        }

        /// <summary>
        /// The other way round: a garment hung on the stand during the walk goes on with the rest,
        /// and what it displaces comes back at the end.
        /// </summary>
        [Test]
        [TestDescription("a hat hung on the stand while a colonist walks over goes on with the duster")]
        internal IEnumerator AHatHungOnTheStandGoesOnToo()
        {
            return Staged(Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                if (!HatsAndAWalk(scene, scenario, out Apparel tuque, out IntVec3 _))
                {
                    return;
                }
                Building_OutfitStand stand = scene.OutfitStand;
                bool hung = false;
                scenario.Check(SwapNow(scenario, scene, onTheWay: () => hung = StockOne(stand, "Apparel_CowboyHat")),
                            name + " walks over and changes into the duster");
                scenario.Check(hung, "and a cowboy hat is hung on the stand on the way");
                scenario.Check(Worn(scene.Colonist, "Apparel_CowboyHat") != null, "the cowboy hat goes on too");
                scenario.Check(tuque.ParentHolder == stand && scene.Comp.StoredOwnerApparelForReading.Contains(tuque),
                            "and the stand keeps the tuque for " + name);
                scenario.Check(SwapNow(scenario, scene), name + " changes back");
                scenario.Check(Worn(scene.Colonist, "Apparel_Tuque") == tuque
                            && Worn(scene.Colonist, "Apparel_CowboyHat") == null,
                            "into the tuque, with the cowboy hat back on the stand");
            }
        }

        /// <summary>
        /// Puts a tuque on the colonist and stands them across the pad, for a change with a walk
        /// to it. False, the check failed, when either cannot be done.
        /// </summary>
        internal bool HatsAndAWalk(Scene scene, Scenario scenario, out Apparel tuque, out IntVec3 across)
        {
            across = new IntVec3(Pad.maxX - 1, 0, Pad.maxZ - 1);
            bool worn = WearOne(scene.Colonist, "Apparel_Tuque");
            tuque = Worn(scene.Colonist, "Apparel_Tuque");
            if (!scenario.Check(worn && across.Standable(Map),
                             scene.Colonist.LabelShort + " puts on a tuque, and there is room to stand across the pad"))
            {
                return false;
            }
            MoveTo(scene.Colonist, across);
            scenario.Note(scene.Colonist.LabelShort + " stands " + Distance(scene, across) + " cells from the stand");
            return true;
        }

        /// <summary>
        /// A stand whose duster shares no layer with the colonist's shirt and trousers still takes
        /// it back. Guards a past bug: such a duster was given to the colonist for good, and the
        /// stand emptied itself, silently.
        ///
        /// <para>That the stand is free proves nothing alone: the driver's fallback for a change
        /// with nothing to wear frees it too. The duster coming off and back onto the stand, the
        /// colonist's own clothes and the stand dressing again are the checks that fail without
        /// the fix.</para>
        /// </summary>
        [Test]
        [TestDescription("a stand whose duster goes on over a colonist's own clothes, "
                         + "displacing nothing, still takes it back")]
        internal IEnumerator UniformOverOwnClothesGoesBack()
        {
            return Staged(Body, StageKit.NonDisplacing);

            IEnumerator Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                yield return Swap(scene, scenario, name + " changes into the duster");
                Apparel duster = scene.Comp.IssuedUniformForReading.Count > 0
                    ? scene.Comp.IssuedUniformForReading[0]
                    : null;
                scenario.Check(duster != null, "the stand lends the duster to " + name);
                scenario.Check(scene.Comp.StoredOwnerApparelForReading.Count == 0,
                            "and keeps none of " + name + "'s clothes: the duster covers neither "
                            + "shirt nor trousers");
                if (duster == null)
                {
                    yield break;
                }

                yield return Swap(scene, scenario, name + " changes back");
                scenario.Check(!scene.Colonist.apparel.WornApparel.Contains(duster), "the duster came off");
                scenario.Check(duster.ParentHolder == scene.OutfitStand, "and is back on the stand");
                scenario.Check(scene.Colonist.apparel.WornApparel.Count == 2,
                            name + " still has their own shirt and trousers on");
                scenario.Check(!scene.Comp.OnShift, "the stand is free again");
                scenario.Check(SwapPlan.WouldDress(scene.Colonist, scene.OutfitStand), "and would dress someone again");
            }
        }

        /// <summary>
        /// Change the whole outfit: the colonist ends up in the stand's duster alone, and gets
        /// every garment back. The colonist wears a shirt and trousers under a parka, and only the
        /// parka shares the duster's layer, so whatever happens to the shirt and trousers is the
        /// setting's doing. An empty stand must still dress nobody, which fails if the whole-outfit
        /// pass runs before the stand's check that it has something to hand out
        /// (<see cref="SwapPlan.BuildDress"/>).
        /// </summary>
        [Test]
        [TestDescription("with Change the whole outfit ticked, a colonist changes every garment "
                         + "at the stand and gets them all back")]
        internal IEnumerator WholeOutfitChangesAndComesBack()
        {
            return Staged(Body);

            IEnumerator Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                List<Apparel> before = new List<Apparel>(scene.Colonist.apparel.WornApparel);
                if (!scenario.Check(before.Count >= 3, name + " wears a shirt, trousers and a parka"))
                {
                    yield break;
                }
                scene.Comp.SetFullChange(true);
                scenario.Note("Change the whole outfit is ticked on the stand");

                yield return Swap(scene, scenario, name + " changes into the duster");
                scenario.Check(scene.Comp.OnShift, name + " is on shift at this stand");
                List<Apparel> worn = scene.Colonist.apparel.WornApparel;
                scenario.Check(before.TrueForAll(a => !worn.Contains(a)),
                            "every garment " + name + " arrived in came off");
                scenario.Check(scene.Comp.StoredOwnerApparelForReading.Count == before.Count,
                            "and the stand keeps all " + before.Count + " for " + name);
                scenario.Check(worn.Count > 0, name + " is wearing the duster, not nothing");

                // The way back follows what the stand keeps, not the setting.
                scene.Comp.SetFullChange(false);
                scenario.Note("Change the whole outfit is unticked again");
                yield return Swap(scene, scenario, name + " changes back");
                scenario.Check(before.TrueForAll(scene.Colonist.apparel.WornApparel.Contains),
                            "all " + before.Count + " came back on");
                scenario.Check(!scene.Comp.OnShift, "the stand is free again");

                scene.Comp.SetFullChange(true);
                ClearStand(scene.OutfitStand);
                scenario.Check(!SwapPlan.WouldDress(scene.Colonist, scene.OutfitStand),
                            "emptied, with the setting ticked, the stand dresses nobody");
            }
        }
    }
}
