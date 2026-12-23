// Optional Linux integration probe. Build against VISE v0.9.7's offline test harness
// with its tests directory on the include path and the ecosystem test link inputs.
#define main vise_ecosystem_main
#include "luau_ecosystem_tests.cpp"
#undef main

bool probe(std::filesystem::path source, std::filesystem::path fixture) {
    TempDir dir("rydeme-config");
    CHECK(!dir.path.empty());
    std::filesystem::create_directories(dir.path/"lib");
    std::filesystem::create_directories(dir.path/".data");
    std::filesystem::create_directories(dir.path/"lib/rydeme/storage");
    for (auto name : {"preferences.luau","stats.luau"})
        std::filesystem::copy_file(source/"rydeme/lib/storage"/name,dir.path/"lib/rydeme/storage"/name);
    for (auto name : {"rdyeme_profiles.luau","rdyeme_config.luau"})
        std::filesystem::copy_file(source/"lib"/name,dir.path/"lib"/name);
    for (auto name : {"rdyeme_career.luau","rdyeme_rating.luau","rdyeme_util.luau"})
        std::filesystem::copy_file(source/"lib"/name,dir.path/"lib"/name);
    CHECK(dir.write("lib/vise_helpers.luau","return {}"));
    std::filesystem::copy_file(fixture/"career/rdyeme_partner.json",dir.path/".data/rdyeme_partner.json");
    CHECK(dir.write("rdyeme_partner.luau",R"(
        require("rdyeme_config").unifiedFixture=true
        local stats=require("rydeme/storage/stats")
        assert(stats.now.money==400 and stats.now.rides==12)
        stats.offer("decline")
        assert(stats.now.declined==1)
    )"));
    auto publish = [&](const char* revision) {
        for (auto name : {"rdyeme_sync.luau",".data/rdyeme_sync.json"})
            std::filesystem::copy_file(fixture/revision/name,dir.path/name,
                                       std::filesystem::copy_options::overwrite_existing);
    };
    publish("a");
    CHECK(dir.write("listener.luau",R"(
        local pref=require("rydeme/storage/preferences")
        local config=require("rdyeme_config")
        local tick=0
        pref.listen()
        vise.on_tick(function()
            tick+=1
            if tick==5 then pref.reload() end
            pref.refresh(tick,tick==3)
            vise.log(tostring(tick).."/"..tostring(config.fares.base).."/"..tostring((pref.messages.door or {})[1]))
        end)
    )"));
    Host host;
    CHECK(host.start() && host.watch(dir.path)==VISE_OK);
    CHECK(host.core.dispatch(0.0)==VISE_OK && host.core.dispatch(0.25)==VISE_OK);
    CHECK(host.logs.last_info()=="1/29/First");
    publish("b");
    CHECK(host.core.dispatch(0.25)==VISE_OK && host.core.dispatch(0.25)==VISE_OK);
    CHECK(host.logs.last_info()=="3/29/First");
    CHECK(host.core.dispatch(0.25)==VISE_OK && host.logs.last_info()=="4/31/Second");
    CHECK(host.core.dispatch(0.25)==VISE_OK && host.logs.last_info()=="5/31/Second");
    CHECK(host.logs.errors.empty());
    vise::luau::ScriptStorage saved(dir.path/".data/rdyeme_partner.json");
    CHECK(saved.load());
    auto slots=saved.get("rdyeme_profiles_v1");
    CHECK(slots && slots->is_object());
    auto& fields=std::get<vise::luau::DataObject>(slots->value);
    CHECK(std::get<std::string>(fields.at("lucia").value).find(R"("declined":1)")!=std::string::npos);
    std::puts("Migrated counters reloaded from disk");
    return true;
}
int main(int argc,char** argv) {
    return argc==3 && probe(argv[1],argv[2]) ? 0 : 1;
}
