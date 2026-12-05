# native/app-libraw.cmake

应用和原生测试复用该配置编译带尼康 HE/HE* 解码器的 LibRaw 快照，准备步骤见 [源码准备](scripts_setup-libraw.sh.md)。配置检查 nikonhe.cpp，过滤占位实现，保留许可证，并按 SPEKTRALAB_LIBRAW_OPENMP 配置并行处理。
