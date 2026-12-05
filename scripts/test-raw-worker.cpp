#include "../native/raw_decode.hpp"
#include <algorithm>
#include <bit>
#include <cstdio>
#include <filesystem>
#include <memory>
#include <unistd.h>
#include <cstdint>
#include <exception>
#include <iostream>
#include <stdexcept>
#include <thread>

namespace {
struct Fingerprint {
    uint32_t width, height;
    uint64_t hash;
    bool operator==(const Fingerprint&) const = default;
};

Fingerprint fingerprint(const spk::io::DecodedRaw& raw) {
    if (!raw.width || !raw.height || raw.rgb.size() != size_t(raw.width) * raw.height * 3)
        throw std::runtime_error("Invalid decoded dimensions");
    uint64_t hash = 14695981039346656037ull;
    for (float value : raw.rgb) {
        hash ^= std::bit_cast<uint32_t>(value);
        hash *= 1099511628211ull;
    }
    return {raw.width, raw.height, hash};
}
Fingerprint decode(const std::string& path) {
    return fingerprint(harmony_raw::decode(path));
}

Fingerprint decode_packed(const std::string& path) {
    std::vector<uint16_t> samples;
    harmony_raw::DecodeOptions options;
    options.rgb16 = &samples;
    auto raw = harmony_raw::decode(path, options);
    if (!raw.rgb.empty() || samples.size() != size_t(raw.width) * raw.height * 3) throw std::runtime_error("Invalid packed RAW dimensions");
    Fingerprint pixels{raw.width, raw.height, 14695981039346656037ull};
    for (auto sample : samples) {
        pixels.hash ^= std::bit_cast<uint32_t>(static_cast<float>(double(sample) / 65535.0));
        pixels.hash *= 1099511628211ull;
    }
    return pixels;
}

void check_picker_fd(const std::string& path) {
    std::unique_ptr<FILE, decltype(&std::fclose)> input(std::fopen(path.c_str(), "rb"), std::fclose);
    if (!input) throw std::runtime_error("Cannot open fixture");
    const int fd = fileno(input.get());
    const auto size = std::filesystem::file_size(path);
    harmony_raw::DecodeOptions preview;
    preview.half_size = true;
    preview.max_long_edge = 800;
    bool rejected = false;
    try { harmony_raw::decode_fd(fd, 16, preview); }
    catch (const std::exception&) { rejected = true; }
    if (!rejected) throw std::runtime_error("Truncated provider stream was accepted");
    if (lseek(fd, 17, SEEK_SET) != 17) throw std::runtime_error("Cannot seek fixture");
    auto actual = fingerprint(harmony_raw::decode_fd(fd, size, preview));
    if (lseek(fd, 0, SEEK_CUR) != 17) throw std::runtime_error("Decoder moved caller offset");
    if (actual != fingerprint(harmony_raw::decode(path, preview)) ||
        std::max(actual.width, actual.height) != 800)
        throw std::runtime_error("Provider preview differs from file preview");
    std::cout << "PASS truncated stream, borrowed FD offset and recovered preview pixels" << std::endl;
}
}

int main(int argc, char** argv) {
    if (argc == 3) {
        std::string mode(argv[1]);
        Fingerprint pixels{};
        if (mode == "--packed") {
            pixels = decode_packed(argv[2]);
        } else if (mode == "--reference") {
            pixels = decode(argv[2]);
        } else return 2;
        std::cout << pixels.width << ' ' << pixels.height << ' ' << pixels.hash << std::endl;
        return 0;
    }
    if (argc != 2) return 2;
    try {
        const std::string path = argv[1];
        check_picker_fd(path);
        Fingerprint expected{};
        for (int i = 0; i < 16; ++i) {
            Fingerprint actual{};
            std::exception_ptr error;
            // Each caller exits, matching task-pool worker retirement.
            std::thread caller([&] {
                try {
                    if (i == 0 || i == 8) {
                        bool rejected = false;
                        try { harmony_raw::decode(path + ".missing"); }
                        catch (const std::exception&) { rejected = true; }
                        if (!rejected) throw std::runtime_error("Missing input was accepted");
                    }
                    actual = decode(path);
                } catch (...) { error = std::current_exception(); }
            });
            caller.join();
            if (error) std::rethrow_exception(error);
            if (i == 0) expected = actual;
            if (actual != expected) throw std::runtime_error("Decoded pixels changed");
            std::cout << "PASS retired caller " << i + 1 << " hash=" << actual.hash << std::endl;
        }
        if (decode_packed(path) != expected)
            throw std::runtime_error("Packed export differs from reference pixels");
        Fingerprint results[2]{};
        std::exception_ptr errors[2];
        std::thread callers[2];
        for (int i = 0; i < 2; ++i) callers[i] = std::thread([&, i] {
            try { results[i] = decode(path); }
            catch (...) { errors[i] = std::current_exception(); }
        });
        for (auto& caller : callers) caller.join();
        for (int i = 0; i < 2; ++i) {
            if (errors[i]) std::rethrow_exception(errors[i]);
            if (results[i] != expected) throw std::runtime_error("Concurrent result changed");
        }
        std::cout << "PASS 18 decodes, 2 rejected inputs, caller retirement and concurrent callers" << std::endl;
    } catch (const std::exception& error) {
        std::cerr << error.what() << std::endl;
        return 1;
    }
}
