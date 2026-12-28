/*
 * This file is part of the AzerothCore Project. See AUTHORS file for Copyright information
 *
 * This program is free software; you can redistribute it and/or modify it
 * under the terms of the GNU General Public License as published by the
 * Free Software Foundation; either version 2 of the License, or (at your
 * option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT
 * ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
 * FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License
 * for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <https://www.gnu.org/licenses/>.
 */

// Game headers first: ScriptMgr.h pulls in script registries whose hook macros run from SpellInfo.
#include "DBCStructure.h"
#include "ScriptMgr.h"
#include "ScriptDefines/AllSpellScript.h"
#include "SharedDefines.h"
#include "SpellInfo.h"
#include "SpellInfoTestHelper.h"
#include <gtest/gtest.h>
#include <array>
#include <memory>
#include <utility>
#include <vector>

namespace
{
constexpr uint32 SPELL_BANE_OF_AGONY_R1 = 980;
constexpr uint32 SPELL_BANE_OF_AGONY_R2 = 1014;
constexpr uint32 SPELL_BANE_OF_AGONY_R3 = 6217;
constexpr uint32 SPELL_BANE_OF_AGONY_R4 = 11711;
constexpr uint32 SPELL_BANE_OF_AGONY_R5 = 11712;
constexpr uint32 SPELL_BANE_OF_AGONY_R6 = 11713;
constexpr uint32 SPELL_BANE_OF_DOOM = 603;
constexpr uint32 SPELL_BANE_OF_HAVOC = 1225228;
constexpr uint32 SPELL_BANE_OF_HAVOC_TRACKER = 1243338;

class SpellBaneSpecificityTest : public ::testing::Test
{
protected:
    static void SetUpTestSuite()
    {
        // IsAuraExclusiveBySpecificWith dispatches through the AllSpellScript hook registry.
        ScriptRegistry<AllSpellScript>::InitEnabledHooksIfNeeded(ALLSPELLHOOK_END);
    }

    // Builds a Warlock spell with the family flags its client row carries and its cached specificity,
    // as SpellMgr::LoadSpellSpecificAndAuraState would set it.
    static std::unique_ptr<SpellInfo> BuildWarlockSpell(uint32 id, uint32 dispel,
        uint32 flags0 = 0, uint32 flags1 = 0, uint32 flags2 = 0)
    {
        auto spell = SpellInfoBuilder()
            .WithId(id)
            .WithSpellFamilyName(SPELLFAMILY_WARLOCK)
            .WithSpellFamilyFlags(flags0, flags1, flags2)
            .BuildUnique();
        spell->Dispel = dispel;
        spell->_spellSpecific = spell->LoadSpellSpecific();
        return spell;
    }

    static std::unique_ptr<SpellInfo> BaneOfAgony()
    {
        return BuildWarlockSpell(SPELL_BANE_OF_AGONY_R1, DISPEL_CURSE, 1024, 0, 0);
    }

    static std::unique_ptr<SpellInfo> CurseOfWeakness()
    {
        return BuildWarlockSpell(702, DISPEL_CURSE, 32768, 0, 0);
    }
};

TEST_F(SpellBaneSpecificityTest, BaneSpellsAreClassifiedAsBane)
{
    std::vector<std::pair<uint32, std::array<uint32, 3>>> const banes = {
        { SPELL_BANE_OF_AGONY_R1, { 1024, 0, 0 } },
        { SPELL_BANE_OF_AGONY_R2, { 1024, 0, 0 } },
        { SPELL_BANE_OF_AGONY_R3, { 1024, 0, 0 } },
        { SPELL_BANE_OF_AGONY_R4, { 1024, 0, 0 } },
        { SPELL_BANE_OF_AGONY_R5, { 1024, 0, 0 } },
        { SPELL_BANE_OF_AGONY_R6, { 1024, 0, 0 } },
        { SPELL_BANE_OF_DOOM,     { 0x80000000u, 2, 0 } },
        { SPELL_BANE_OF_HAVOC,    { 0, 0, 0 } },
    };

    for (auto const& [id, flags] : banes)
    {
        auto spell = BuildWarlockSpell(id, DISPEL_CURSE, flags[0], flags[1], flags[2]);
        EXPECT_EQ(spell->GetSpellSpecific(), SPELL_SPECIFIC_BANE) << "spell " << id;
    }
}

TEST_F(SpellBaneSpecificityTest, CursesRemainCurseSpecific)
{
    struct CurseRow
    {
        uint32 Id;
        uint32 Flags0;
        uint32 Flags1;
        uint32 Flags2;
    };

    std::vector<CurseRow> const curses = {
        { 702,   32768,      0,       0 },      // Curse of Weakness r1
        { 704,   0x80000000u, 2097152, 0 },     // Curse of Recklessness r1
        { 1010,  0x80000000u, 0,       0 },     // Curse of Idiocy r1
        { 1490,  4194304,    512,     0 },      // Curse of the Elements r1
        { 1714,  0x80000000u, 0,       2560 },  // Curse of Tongues r1
        { 18223, 4194304,    0,       262144 }, // Curse of Exhaustion
    };

    for (CurseRow const& curse : curses)
    {
        auto spell = BuildWarlockSpell(curse.Id, DISPEL_CURSE, curse.Flags0, curse.Flags1, curse.Flags2);
        EXPECT_EQ(spell->GetSpellSpecific(), SPELL_SPECIFIC_CURSE) << "spell " << curse.Id;
    }
}

TEST_F(SpellBaneSpecificityTest, BaneAndCurseAreNotExclusive)
{
    auto bane = BaneOfAgony();
    auto curse = CurseOfWeakness();

    // A Bane and a Curse from the same warlock stand on one target together.
    EXPECT_FALSE(bane->IsAuraExclusiveBySpecificWith(curse.get()));
    EXPECT_FALSE(curse->IsAuraExclusiveBySpecificWith(bane.get()));
    EXPECT_FALSE(bane->IsAuraExclusiveBySpecificPerCasterWith(curse.get()));
    EXPECT_FALSE(curse->IsAuraExclusiveBySpecificPerCasterWith(bane.get()));
}

TEST_F(SpellBaneSpecificityTest, TwoBanesConflictForTheSameCaster)
{
    std::vector<std::unique_ptr<SpellInfo>> banes;
    banes.push_back(BaneOfAgony());
    banes.push_back(BuildWarlockSpell(SPELL_BANE_OF_AGONY_R2, DISPEL_CURSE, 1024, 0, 0));
    banes.push_back(BuildWarlockSpell(SPELL_BANE_OF_DOOM, DISPEL_CURSE, 0x80000000u, 2, 0));
    banes.push_back(BuildWarlockSpell(SPELL_BANE_OF_HAVOC, DISPEL_CURSE, 0, 0, 0));

    for (std::unique_ptr<SpellInfo> const& first : banes)
    {
        for (std::unique_ptr<SpellInfo> const& second : banes)
        {
            if (first == second)
                continue;

            EXPECT_TRUE(first->IsAuraExclusiveBySpecificPerCasterWith(second.get()))
                << first->Id << " vs " << second->Id;
            // Banes only conflict per caster; two warlocks' Banes may share a target.
            EXPECT_FALSE(first->IsAuraExclusiveBySpecificWith(second.get()))
                << first->Id << " vs " << second->Id;
        }
    }
}

TEST_F(SpellBaneSpecificityTest, CursesStillConflictForTheSameCaster)
{
    auto weakness = CurseOfWeakness();
    auto tongues = BuildWarlockSpell(1714, DISPEL_CURSE, 0x80000000u, 0, 2560);

    EXPECT_TRUE(weakness->IsAuraExclusiveBySpecificPerCasterWith(tongues.get()));
    EXPECT_TRUE(tongues->IsAuraExclusiveBySpecificPerCasterWith(weakness.get()));
    EXPECT_FALSE(weakness->IsAuraExclusiveBySpecificWith(tongues.get()));
    EXPECT_FALSE(tongues->IsAuraExclusiveBySpecificWith(weakness.get()));
}

TEST_F(SpellBaneSpecificityTest, BaneOfHavocTrackerIsNotABane)
{
    // The hidden tracker on the warlock is not a Bane: it must not displace the curse on the target.
    auto tracker = BuildWarlockSpell(SPELL_BANE_OF_HAVOC_TRACKER, DISPEL_NONE, 0, 0, 0);
    EXPECT_EQ(tracker->GetSpellSpecific(), SPELL_SPECIFIC_NORMAL);
}
}
