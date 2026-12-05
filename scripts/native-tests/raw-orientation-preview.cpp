#include <cstdio>
#include <string>
#include <iostream>
#include <libraw/libraw.h>

// Produce the reduced, camera-oriented RGB raster consumed by raw_orientation.py.
int main(int argc, char** argv) {
    if (argc != 2) return 2;
    if (std::string(argv[1]) == "--version") {
        std::cout << LibRaw::version() << '\n';
        return 0;
    }
    LibRaw raw;
    raw.imgdata.params.half_size = 1;
    raw.imgdata.params.use_camera_wb = 1;
    int status = raw.open_file(argv[1]);
    if (!status) status = raw.unpack();
    if (!status) status = raw.dcraw_process();
    if (status) {
        std::cerr << libraw_strerror(status) << '\n';
        return 1;
    }
    auto* image = raw.dcraw_make_mem_image(&status);
    if (!image || status || image->type != LIBRAW_IMAGE_BITMAP ||
        image->colors != 3 || image->bits != 8) {
        LibRaw::dcraw_clear_mem(image);
        return 1;
    }
    std::printf("P6\n%u %u\n255\n", unsigned(image->width), unsigned(image->height));
    const bool complete = std::fwrite(image->data, 1, image->data_size, stdout) == image->data_size;
    LibRaw::dcraw_clear_mem(image);
    return complete && std::fflush(stdout) == 0 ? 0 : 1;
}
