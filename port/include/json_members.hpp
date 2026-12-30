// Splits one JSON object or list into its members without touching their text.
#pragma once
#include <string_view>
#include <vector>

namespace perpetuity {

struct Member {
    std::string_view name; // empty in a list
    std::string_view value;
};

inline bool members(std::string_view s, std::vector<Member>& out)
{
    std::size_t i = 0;
    const auto space = [&] {
        while (i < s.size() && (s[i] == ' ' || s[i] == '\t' || s[i] == '\r' || s[i] == '\n'))
            ++i;
    };
    const auto text = [&] {
        for (++i; i < s.size() && s[i] != '"'; ++i)
            if (s[i] == '\\')
                ++i;
        return i < s.size() ? (++i, true) : false;
    };
    space();
    if (i >= s.size() || (s[i] != '{' && s[i] != '['))
        return false;
    const bool object = s[i++] == '{';
    const char close = object ? '}' : ']';
    for (space(); i < s.size() && s[i] != close; space()) {
        if (s[i] == ',') {
            ++i;
            continue;
        }
        Member m;
        if (object) {
            const std::size_t k = i;
            if (s[i] != '"' || !text())
                return false;
            m.name = s.substr(k + 1, i - k - 2);
            space();
            if (i >= s.size() || s[i++] != ':')
                return false;
            space();
        }
        const std::size_t v = i;
        for (int depth = 0; i < s.size();) {
            const char c = s[i];
            if (c == '"') {
                if (!text())
                    return false;
                continue;
            }
            if (depth == 0 && (c == ',' || c == close))
                break;
            depth += (c == '{' || c == '[') - (c == '}' || c == ']');
            ++i;
        }
        m.value = s.substr(v, i - v);
        if (m.value.empty())
            return false;
        out.push_back(m);
    }
    return i < s.size();
}

} // namespace perpetuity
