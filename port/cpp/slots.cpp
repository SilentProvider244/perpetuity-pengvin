// Perpetuity's native half on PengVIn: tells the script which story save is loaded, and its settings.
#include "json_members.hpp"
#include "slot_tracker.hpp"

#include <pengvin_mod.h>
#include <vise.hpp>

#include <atomic>
#include <chrono>
#include <cstdio>
#include <fstream>
#include <string>
#include <iterator>
#include <string_view>
#include <vector>

namespace {

constexpr std::string_view query_event = "inperpetuity.slots.query";
constexpr std::string_view current_event = "inperpetuity.slots.current";
constexpr std::string_view import_event = "inperpetuity.slots.import";
constexpr std::string_view saved_event = "inperpetuity.slots.saved";
constexpr std::string_view followed_event = "inperpetuity.slots.followed";
constexpr std::string_view settings_event = "inperpetuity.settings";
constexpr std::string_view language_event = "inperpetuity.language";
constexpr std::string_view watch_event = "inperpetuity.wall.watch";
constexpr std::string_view pointer_event = "inperpetuity.wall.pointer";
constexpr std::size_t part_bytes = 24 * 1024;
constexpr std::string_view story_blob = "Save Game Data";

perpetuity::SlotTracker g_slots;
const pengvin_host_api_t* g_pengvin = nullptr;
std::uint64_t g_watch = 0;
vise::Host g_vise{};
vise_handle_t g_query{};
vise_handle_t g_language_pick{};
vise_handle_t g_followed{};
vise_handle_t g_tick{};
vise_handle_t g_wall_watch{};
std::atomic<bool> g_bank{true};
std::atomic<bool> g_fade{true};
std::atomic<unsigned> g_language{1}; // 1 is English
std::atomic<unsigned> g_raids{2}; // 1 rare, 2 normal, 3 often
std::atomic<unsigned> g_street{2};
std::atomic<bool> g_timer{false};
std::atomic<bool> g_turf{false};
std::atomic<bool> g_settings_due{true};
// Mouse movement for the graffiti wall. The script renews its request every 0.4 s while the wall is open.
std::atomic<std::uint64_t> g_mouse_until{0};
std::atomic<int> g_mouse_x{0};
std::atomic<int> g_mouse_y{0};
std::atomic<int> g_mouse_wheel{0}; // in 1/120 of a notch
// Writes the setting in PengVIn, as its own menu does. 1 is English.
std::atomic<bool (*)(unsigned)> g_store_language{nullptr};

std::uint64_t now_ms() noexcept
{
    using namespace std::chrono;
    return static_cast<std::uint64_t>(
        duration_cast<milliseconds>(steady_clock::now().time_since_epoch()).count());
}

// Dear Diary puts older saves into other slots. The campaign that belongs to such a save lies in placed/<slot> then, until
// the title itself saves there.
bool placed_campaign(std::string_view slot, std::string& out)
{
    if (!g_pengvin || !g_pengvin->data_dir.data)
        return false;
    const std::string own{reinterpret_cast<const char*>(g_pengvin->data_dir.data), g_pengvin->data_dir.len};
    for (const char* mod : {"/../DearDiary", "/../dear-diary"}) {
        std::ifstream file(own + mod + "/save_diary/placed/" + std::string(slot) + "/perpetuity.json", std::ios::binary);
        if (!file)
            continue;
        out.assign(std::istreambuf_iterator<char>(file), {});
        return true;
    }
    return false;
}

bool send_part(std::string_view slot, std::string_view key, int n, bool last, std::string_view value)
{
    std::string json = "{\"k\":\"" + std::string(slot) + "." + std::string(key) + "\",\"n\":" + std::to_string(n) +
                       ",\"last\":" + (last ? "true" : "false");
    if (!value.empty())
        json += ",\"v\":" + std::string(value);
    json += "}";
    return g_vise.emit_event(import_event, {json.data(), json.size()}, VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF) == VISE_OK;
}

// Hands the script the campaign of a placed save, in parts: an event carries 32 KiB. The script stores it under the slot
// before it hears which slot is loaded. False: not all of it could be sent, it is tried again from the start.
bool send_campaign(std::string_view slot, std::string_view json)
{
    std::vector<perpetuity::Member> keys;
    if (!perpetuity::members(json, keys))
        return false;
    for (const std::string_view key : {"campaign", "encounterReports", "inPerpetuityJournalV1", "worldNews"})
        if (!send_part(slot, key, 0, true, {}))
            return false;
    for (const auto& key : keys) {
        std::vector<perpetuity::Member> parts;
        if (!perpetuity::members(key.value, parts))
            return false;
        const bool list = key.value.front() == '[';
        std::string chunk;
        int n = 0;
        for (const auto& part : parts) {
            const std::string piece = list ? std::string(part.value) : "\"" + std::string(part.name) + "\":" + std::string(part.value);
            if (piece.size() > part_bytes)
                return false;
            if (!chunk.empty() && chunk.size() + piece.size() > part_bytes) {
                if (!send_part(slot, key.name, ++n, false, (list ? "[" : "{") + chunk + (list ? "]" : "}")))
                    return false;
                chunk.clear();
            }
            chunk += (chunk.empty() ? "" : ",") + piece;
        }
        if (!send_part(slot, key.name, ++n, true, (list ? "[" : "{") + chunk + (list ? "]" : "}")))
            return false;
    }
    return true;
}

// Runs on the title's save thread.
void on_read(std::uintptr_t, pengvin_utf8_t container, const pengvin_save_blobs_t* blobs) noexcept
{
    if (!blobs || !blobs->title_touches || !container.data)
        return;
    const pengvin_utf8_t data{reinterpret_cast<const std::uint8_t*>(story_blob.data()), story_blob.size()};
    if (blobs->title_touches(blobs->ctx, data))
        g_slots.loaded({reinterpret_cast<const char*>(container.data), container.len}, now_ms());
}

// The title keeps one playthrough in several containers: autosaves go to one, a save made by hand
// to another. The campaign has to follow into the container that was written last.
void on_write(std::uintptr_t, pengvin_utf8_t container, const pengvin_save_blobs_t* blobs) noexcept
{
    if (!blobs || !blobs->title_touches || !container.data)
        return;
    const pengvin_utf8_t data{reinterpret_cast<const std::uint8_t*>(story_blob.data()), story_blob.size()};
    if (blobs->title_touches(blobs->ctx, data))
        g_slots.writing({reinterpret_cast<const char*>(container.data), container.len});
}

void on_write_done(std::uintptr_t, pengvin_utf8_t container, bool accepted) noexcept
{
    if (container.data)
        g_slots.written({reinterpret_cast<const char*>(container.data), container.len}, accepted);
}

void clear_mouse() noexcept
{
    g_mouse_x.store(0);
    g_mouse_y.store(0);
    g_mouse_wheel.store(0);
}

void send_mouse() noexcept
{
    const auto until = g_mouse_until.load();
    if (until == 0)
        return;
    if (now_ms() >= until) {
        g_mouse_until.store(0);
        clear_mouse();
        return;
    }
    const int x = g_mouse_x.exchange(0);
    const int y = g_mouse_y.exchange(0);
    const int notches = g_mouse_wheel.load() / 120;
    if (notches != 0)
        g_mouse_wheel.fetch_sub(notches * 120);
    if (x == 0 && y == 0 && notches == 0)
        return;
    // Only the movement counts. Width and height scale it: 1600 x 900 is one wall unit per mouse count.
    char json[128];
    const int n = std::snprintf(json, sizeof(json), R"({"x":0,"y":0,"w":1600,"h":900,"dx":%d,"dy":%d,"wheel":%d,"relative":true})", x, y, notches);
    (void)g_vise.emit_event(pointer_event, {json, static_cast<std::size_t>(n)}, VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF);
}

// The payload is {"active":true} or {"active":false}.
void VISE_CALL on_wall_watch(void*, vise_str_view_t, vise_str_view_t payload) noexcept
{
    const bool open = vise::view(payload).find("true") != std::string_view::npos;
    if (!open || g_mouse_until.load() == 0)
        clear_mouse();
    g_mouse_until.store(open ? now_ms() + 1000 : 0);
}

// The launcher changes a setting on its own thread; the script hears of it on the next script tick.
void VISE_CALL on_tick(void*, double) noexcept
{
    send_mouse();
    perpetuity::SlotTracker::Saved saved;
    if (g_slots.take_saved(saved)) {
        char json[96];
        const int n = std::snprintf(json, sizeof(json), R"({"generation":%u,"load":%u,"slot":"%s"})", saved.generation,
                                    saved.load, saved.slot.data());
        if (g_vise.emit_event(saved_event, {json, static_cast<std::size_t>(n)},
                              VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF) != VISE_OK)
            g_slots.untake(saved);
    }
    if (!g_settings_due.exchange(false))
        return;
    char json[160];
    const int n = std::snprintf(json, sizeof(json), R"({"bank":%s,"fade":%s,"language":%u,"raids":%u,"street":%u,"timer":%s,"turf":%s})", g_bank.load() ? "true" : "false",
                                g_fade.load() ? "true" : "false", g_language.load(), g_raids.load(), g_street.load(),
                                g_timer.load() ? "true" : "false", g_turf.load() ? "true" : "false");
    if (g_vise.emit_event(settings_event, {json, static_cast<std::size_t>(n)},
                          VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF) != VISE_OK)
        g_settings_due.store(true);
}

void VISE_CALL on_query(void*, vise_str_view_t, vise_str_view_t payload) noexcept
{
    // The script asks after every load, also after a script reload that lost its settings.
    g_settings_due.store(true);
    const unsigned generation = perpetuity::number(vise::view(payload), "\"generation\"");
    std::array<char, 9> slot{};
    // No answer: the script asks again a second later.
    if (!g_slots.current(now_ms(), generation, slot))
        return;
    // Once per load: after a restart of the script the campaign lies under the slot itself.
    static unsigned told = 0;
    if (std::string campaign; told != generation && placed_campaign({slot.data(), 8}, campaign)) {
        if (!send_campaign({slot.data(), 8}, campaign)) {
            g_vise.log(VISE_LOG_WARN, "Perpetuity: the campaign Dear Diary kept with this save could not be handed over, trying again");
            return;
        }
        g_vise.log(VISE_LOG_INFO, "Perpetuity: this save was put here by Dear Diary, its own campaign comes with it");
    }
    told = generation;
    char json[64];
    const int n = std::snprintf(json, sizeof(json), R"({"generation":%u,"slot":"%s"})", generation, slot.data());
    if (g_vise.emit_event(current_event, {json, static_cast<std::size_t>(n)},
                          VISE_EVENT_EMIT_DEFERRED | VISE_EVENT_EMIT_EXCLUDE_SELF) != VISE_OK)
        g_vise.log(VISE_LOG_WARN, "Perpetuity: the save slot answer could not be queued");
}

// The script has stored its campaign under the save it was told of.
void VISE_CALL on_followed(void*, vise_str_view_t, vise_str_view_t payload) noexcept
{
    const std::string_view json = vise::view(payload);
    g_slots.followed(perpetuity::slot_name(json), perpetuity::number(json, "\"generation\""),
                     perpetuity::number(json, "\"load\""));
}

// Options > Language in Perpetuity's own menu. The payload is {"pick":n}.
void VISE_CALL on_language_pick(void*, vise_str_view_t, vise_str_view_t payload) noexcept
{
    const std::string_view text = vise::view(payload);
    const auto at = text.find_first_of("12345");
    if (at != std::string_view::npos) {
        const unsigned n = static_cast<unsigned>(text[at] - '0');
        const auto store = g_store_language.load();
        if (store && store(n))
            g_language.store(n);
    }
    // Also after a refusal, so that the menu shows what is set.
    g_settings_due.store(true);
}

} // namespace

extern "C" bool perpetuity_watch_saves(const pengvin_host_api_t* host)
{
    if (!host || !host->saves.watch)
        return false;
    g_pengvin = host;
    pengvin_save_watcher_t watcher{};
    watcher.size = sizeof(watcher);
    watcher.on_read = &on_read;
    watcher.on_write = &on_write;
    watcher.on_write_done = &on_write_done;
    g_watch = host->saves.watch(host->saves.ctx, &watcher, 0);
    return g_watch != 0;
}

extern "C" void perpetuity_unwatch_saves()
{
    if (g_watch && g_pengvin && g_pengvin->saves.unwatch)
        (void)g_pengvin->saves.unwatch(g_pengvin->saves.ctx, g_watch);
    g_watch = 0;
    g_pengvin = nullptr;
}

extern "C" vise_status_t VISE_CALL perpetuity_vise_init(const vise_host_api_v1* host, vise_plugin_info_v1* info)
{
    const vise::Host api(host);
    if (const auto rc = api.check(); rc != VISE_OK)
        return rc;
    if (!api.has_events())
        return VISE_ERR_NOT_SUPPORTED;
    if (const auto rc = vise::fill_info(info, "Perpetuity", "0.7.5-1", "wShimp"); rc != VISE_OK)
        return rc;
    g_vise = api;
    auto rc = api.subscribe_event(query_event, on_query, nullptr, &g_query);
    if (rc == VISE_OK) {
        rc = api.register_tick(on_tick, nullptr, &g_tick);
        if (rc != VISE_OK)
            api.unsubscribe_event(g_query);
        else if (api.subscribe_event(language_event, on_language_pick, nullptr, &g_language_pick) != VISE_OK)
            g_language_pick = {}; // the language can still be set in PengVIn's menu
        if (rc == VISE_OK && api.subscribe_event(watch_event, on_wall_watch, nullptr, &g_wall_watch) != VISE_OK)
            g_wall_watch = {}; // the wall still works with keys and controller
        if (rc == VISE_OK && api.subscribe_event(followed_event, on_followed, nullptr, &g_followed) != VISE_OK) {
            g_followed = {};
            api.log(VISE_LOG_WARN, "Perpetuity: a script reload may resume the campaign of the save that was loaded");
        }
    }
    if (rc != VISE_OK) {
        g_query = {};
        g_tick = {};
        g_vise = {};
    }
    return rc;
}

extern "C" void VISE_CALL perpetuity_vise_shutdown(const vise_host_api_v1*)
{
    if (g_vise && vise_handle_valid(g_query))
        g_vise.unsubscribe_event(g_query);
    if (g_vise && vise_handle_valid(g_language_pick))
        g_vise.unsubscribe_event(g_language_pick);
    g_language_pick = {};
    if (g_vise && vise_handle_valid(g_wall_watch))
        g_vise.unsubscribe_event(g_wall_watch);
    g_wall_watch = {};
    g_mouse_until.store(0);
    if (g_vise && vise_handle_valid(g_tick))
        g_vise.unregister_tick(g_tick);
    if (g_vise && vise_handle_valid(g_followed))
        g_vise.unsubscribe_event(g_followed);
    g_query = {};
    g_followed = {};
    g_tick = {};
    g_vise = {};
}

// PengVIn's input thread. The movement is only read, never taken from the game.
extern "C" void perpetuity_mouse(int dx, int dy, int wheel)
{
    if (g_mouse_until.load() == 0)
        return;
    g_mouse_x.fetch_add(dx);
    g_mouse_y.fetch_add(dy);
    // Small values are whole notches, larger ones count 120 per notch.
    g_mouse_wheel.fetch_add(wheel > -60 && wheel < 60 ? wheel * 120 : wheel);
}

extern "C" void perpetuity_on_language(bool (*store)(unsigned))
{
    g_store_language.store(store);
}

extern "C" void perpetuity_set_fade(bool on)
{
    g_fade.store(on);
    g_settings_due.store(true);
}

extern "C" void perpetuity_set_raids(unsigned n)
{
    g_raids.store(n);
    g_settings_due.store(true);
}

extern "C" void perpetuity_set_street(unsigned n)
{
    g_street.store(n);
    g_settings_due.store(true);
}

extern "C" void perpetuity_set_turf(bool on)
{
    g_turf.store(on);
    g_settings_due.store(true);
}

extern "C" void perpetuity_set_timer(bool on)
{
    g_timer.store(on);
    g_settings_due.store(true);
}

extern "C" void perpetuity_set_language(unsigned n)
{
    g_language.store(n);
    g_settings_due.store(true);
}

extern "C" void perpetuity_set_bank(bool on)
{
    g_bank.store(on);
    g_settings_due.store(true);
}
