#pragma once

#include "dfhack_shared.h"

#include <string>

struct Config
{
    Config();
    void load(color_ostream & out);
    void save(color_ostream & out);
    template<typename T>
    void set(color_ostream & out, T & saved, const T & value)
    {
        if (saved == value)
        {
            return;
        }
        saved = value;
        save(out);
    }
    template<typename T>
    void set(color_ostream & out, volatile T & saved, const T & value)
    {
        set(out, saved, (const volatile T &)value);
    }

    bool write_console;
    bool write_log;
    bool camera;
    std::string manage_labors;
    bool manage_nobles;
    // false (default, owner: "turn off the squad maker ... im leading by
    // example"): df-ai never creates, fills, merges or dismisses squads; the
    // player owns squad membership. df-ai still arms, trains, schedules and
    // commands the squads that exist.
    bool manage_squads;
    uint8_t cancel_announce;
    bool allow_pause;
    bool direct_trade;
    bool manage_justice;
    // jobs DFHack 53 tools now do (suspendmanager, autochop, autobutcher,
    // tailor, autoslab) are left to them: df-ai enables them and stops doing
    // the same work itself, so the two don't undo each other
    bool dfhack_handoff;
    // owner rule (Q13): no tavern keepers. Drunk brawls in a full-militia
    // fort turned lethal; with this false df-ai fills no TAVERN_KEEPER slot
    // and takes every keeper at the fort off duty (dwarves drink from barrels)
    bool tavern_keepers;
    // owner Q40 (run 431): "cap the soldiers at 60 and have them constantly
    // train". army_cap = most citizens df-ai keeps in squads (0 = no cap);
    // train_all_year = every squad trains every month of its training routine
    // (squads on a guard post that month guard instead) rather than 3 of 12.
    int32_t army_cap;
    bool train_all_year;
    // owner Q41 (run 435): "the hauling, brewing, milling work order jobs can
    // be done by anyone available. stop limiting dwarves and their jobs."
    // With train_all_year, this percent of each squad (at least 2) follows
    // the training order each month; the rest have no order and do civilian
    // work. 100 = the whole squad trains (run 431's behaviour).
    int32_t train_share;
    bool random_embark;
    std::string random_embark_world;
    int32_t world_size;
    int16_t embark_width;
    int16_t embark_height;
};

extern Config config;
