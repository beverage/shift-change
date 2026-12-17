using Verse;

namespace ShiftChange
{
    /// <summary>
    /// Where a job happens, as both the dressing and the change-back directions
    /// read it: the cell its target names, and the cell with a room that stands
    /// in for it. The two differ only for a solid target, a rock face, a wall or
    /// a solid machine, whose own cells belong to no room
    /// (<see cref="Patch_JobInterception.RoomBearing"/>).
    /// <see cref="CompShiftStand.Covers(JobPlace, Map)"/> says which of the two
    /// each kind of catchment reads.
    /// </summary>
    internal readonly struct JobPlace
    {
        /// <summary>The cell the job's target names.</summary>
        internal readonly IntVec3 Cell;

        /// <summary>
        /// <see cref="Cell"/> when it has a room. For a solid target, a cell
        /// beside it that has one, or <see cref="Cell"/> again when none does.
        /// </summary>
        internal readonly IntVec3 RoomCell;

        /// <summary>
        /// The job happens at a thing on another map. It has no cell here, so it is not
        /// <see cref="IsValid"/> and no catchment covers it.
        /// </summary>
        internal readonly bool OnOtherMap;

        internal JobPlace(IntVec3 cell, IntVec3 roomCell, bool onOtherMap = false)
        {
            Cell = cell;
            RoomCell = roomCell;
            OnOtherMap = onOtherMap;
        }

        /// <summary>A place at one ordinary cell, which is its own room cell.</summary>
        internal static JobPlace At(IntVec3 cell)
        {
            return new JobPlace(cell, cell);
        }

        /// <summary>The job names nowhere this mod can read.</summary>
        internal static JobPlace Invalid => At(IntVec3.Invalid);

        /// <summary>The job happens on another map (<see cref="OnOtherMap"/>).</summary>
        internal static JobPlace OtherMap =>
            new JobPlace(IntVec3.Invalid, IntVec3.Invalid, onOtherMap: true);

        /// <summary>A cell on this map.</summary>
        internal bool IsValid => Cell.IsValid;

        /// <summary>
        /// Neither here nor on another map. Such a job keeps a uniform on, where one on another
        /// map does not, so the change-back direction asks this and not <see cref="IsValid"/>.
        /// </summary>
        internal bool Unreadable => !IsValid && !OnOtherMap;

        public override string ToString()
        {
            if (OnOtherMap)
            {
                return "another map";
            }
            return Cell == RoomCell ? Cell.ToString() : Cell + " (room cell " + RoomCell + ")";
        }
    }
}
