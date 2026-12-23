// Compile with the unmodified VISE v0.9.7 storage.cpp. Use a new disposable path.
#include "storage.hpp"
#include <chrono>
#include <iostream>
#include <stdexcept>
using namespace vise::luau;
using namespace std::chrono;
void check(bool ok) { if (!ok) throw std::runtime_error("storage check failed"); }

int main(int argc, char** argv) {
    check(argc == 2 && std::filesystem::create_directory(argv[1]));
    auto file = std::filesystem::path(argv[1]) / "probe.json";
    ScriptStorage store(file), reader(file);
    check(store.set("driver", DataObject{{"stats", DataArray{1., 2.}}}));
    check(reader.load() && *reader.get("driver") == *store.get("driver"));
    for (int i=0; i<200; ++i) {
        if (!store.set("trip_"+std::to_string(i), std::string(500,'x'))) {
            check(reader.load() && reader.size()==store.size());
            std::cout << "first refused row " << i+1 << ", preserved bytes "
                      << std::filesystem::file_size(file) << "\n";
            break;
        }
        if (i==0 || i==59 || i==119) {
            auto start=steady_clock::now();
            for (int n=0; n<100; ++n) check(store.set("counter", double(n)));
            std::cout << std::filesystem::file_size(file) << " bytes, mean "
                      << duration<double,std::micro>(steady_clock::now()-start).count()/100
                      << " us/set\n";
            check(reader.get("counter")==nullptr);
        }
    }
    check(store.clear());
    for (int i=0; i<256; ++i) check(store.set(std::to_string(i),true));
    check(!store.set("overflow",true) && reader.load() && reader.size()==256);
    std::cout << "256-key cap and reload passed\n";
}
