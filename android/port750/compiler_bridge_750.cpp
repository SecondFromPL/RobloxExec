#include "compiler_bridge.h"
#include "httpget_rewrite.h"
#include "numeric_locale.h"
#include "Luau/Compiler.h"
#include "Luau/BytecodeUtils.h"
#include <cstdlib>
#include <cstring>
#include <string>

static bool read_varint(const std::string& data, size_t& offset, uint32_t& result)
{
    result = 0;
    for (unsigned shift = 0; shift < 35; shift += 7)
    {
        if (offset >= data.size()) return false;
        uint8_t byte = uint8_t(data[offset++]);
        result |= uint32_t(byte & 127) << shift;
        if (!(byte & 128)) return true;
    }
    return false;
}

static bool encode_bytecode(std::string& data)
{
    if (data.size() < 3 || uint8_t(data[0]) < 12) return false;
    size_t offset = 2;
    uint32_t count = 0;
    if (!read_varint(data, offset, count) || count > 100000) return false;
    for (uint32_t i = 0; i < count; ++i)
    {
        uint32_t length = 0;
        if (!read_varint(data, offset, length) || length > data.size() - offset) return false;
        offset += length;
    }
    for (;;)
    {
        if (offset >= data.size()) return false;
        uint8_t id = uint8_t(data[offset++]);
        if (!id) break;
        uint32_t name = 0;
        if (!read_varint(data, offset, name)) return false;
    }
    if (!read_varint(data, offset, count) || count > 100000) return false;
    for (uint32_t i = 0; i < count; ++i)
    {
        uint32_t proto_size = 0, type_size = 0, code_size = 0;
        if (!read_varint(data, offset, proto_size) || proto_size > data.size() - offset) return false;
        size_t end = offset + proto_size;
        if (end - offset < 5) return false;
        offset += 5;
        if (!read_varint(data, offset, type_size) || type_size > end - offset) return false;
        offset += type_size;
        if (!read_varint(data, offset, code_size) || size_t(code_size) > (end - offset) / 4) return false;
        size_t code_end = offset + size_t(code_size) * 4;
        while (offset < code_end)
        {
            uint8_t op = uint8_t(data[offset]);
            int length = Luau::getOpLength(LuauOpcode(op));
            if (length <= 0 || size_t(length) * 4 > code_end - offset) return false;
            data[offset] = char(uint8_t(op * 227u));
            offset += size_t(length) * 4;
        }
        offset = end;
    }
    return offset < data.size();
}

extern "C" char* compile_encoded(const char* source, size_t length, size_t* output_size)
{
    *output_size = 0;
    try
    {
#ifndef VERIFY_BRIDGE
        NumericLocale numeric;
        if (!numeric) return nullptr;
#endif
        Luau::CompileOptions options;
        options.optimizationLevel = 0;
        options.debugLevel = 0;
#if defined(__x86_64__)
        std::string bytecode = Luau::compile(rewrite_httpget(std::string_view(source, length)), options);
#else
        std::string bytecode = Luau::compile(std::string(source, length), options);
#endif
        if (bytecode.empty() || (bytecode[0] != 0 && !encode_bytecode(bytecode))) return nullptr;
        char* bytes = static_cast<char*>(std::malloc(bytecode.size()));
        if (bytes)
        {
            std::memcpy(bytes, bytecode.data(), bytecode.size());
            *output_size = bytecode.size();
        }
        return bytes;
    }
    catch (...) { return nullptr; }
}
