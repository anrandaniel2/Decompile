        do
            local function pr(n, v) print('IDX', n, tostring(v)) end
            pr('_13', _13); pr('_14', _14); pr('_15', _15); pr('_16', _16)
            pr('_17', _17); pr('_18', _18); pr('_19', _19); pr('_20', _20)
            pr('_21', _21); pr('_22', _22); pr('_23', _23); pr('_24', _24)
            pr('_25', _25); pr('_26', _26); pr('_27', _27); pr('_28', _28)
            pr('_11', _11); pr('_12', _12); pr('_30', _30); pr('_32', _32)
            local function eq(label, f)
                local names = {'table.insert','table.concat','table.remove','rawset','rawget','select','setmetatable','unpack','next','pcall','print','type','tostring','tonumber','ipairs','pairs','error','assert','require','coroutine.create','string.sub','string.format','math.floor','bit.band','bit.bxor','getfenv','setfenv','loadstring','collectgarbage','newproxy','warn','rawequal','string.rep','table.sort','os.time','os.clock','math.random','string.byte','string.char','game','Instance','delay','spawn','wait','tick'}
                for _, n in ipairs(names) do
                    local parts = {}
                    for w in n:gmatch('[^.]+') do parts[#parts+1] = w end
                    local v = _G
                    for _, p in ipairs(parts) do
                        if type(v) ~= 'table' then v = nil; break end
                        v = v[p]
                    end
                    if v == f then print('EQ', label, n); return end
                end
                print('EQ', label, 'NO MATCH; type=' .. type(f))
            end
            eq('_33', _33)
            eq('_36', _36)
            eq('_30', _30)
            eq('_41', _41)
            eq('_46', _46)
            eq('_9', _9)
            eq('_7', _7)
            eq('_0[530]', _0[530])
        end
        local __cap = { root = _89(), off = _59 }
        local function __esc(s)
            s = s:gsub('[\\%c"]', function(c)
                if c == '\\' then return '\\\\'
                elseif c == '"' then return '\\"'
                elseif c == '\n' then return '\\n'
                elseif c == '\r' then return '\\r'
                elseif c == '\t' then return '\\t'
                else return string.format('\\u%04x', string.byte(c)) end
            end)
            return s
        end
        local function __ser(v, d)
            local t = type(v)
            if t == 'number' then
                local it = math.tointeger(v)
                if it then return string.format('%d', it) end
                if v ~= v or v == math.huge or v == -math.huge then return 'null' end
                return string.format('%.17g', v)
            elseif t == 'string' then return '"' .. __esc(v) .. '"'
            elseif t == 'table' then
                if d > 14 then return '"<deep>"' end
                local parts, n = {}, 0
                for k, val in pairs(v) do
                    n = n + 1
                    if n > 80000 then parts[#parts + 1] = '"<trunc>"'; break end
                    local ks
                    if type(k) == 'number' then ks = '"' .. tostring(k) .. '"'
                    else ks = '"' .. __esc(tostring(k)) .. '"' end
                    parts[#parts + 1] = ks .. ':' .. __ser(val, d + 1)
                end
                return '{' .. table.concat(parts, ',') .. '}'
            elseif t == 'function' then return '"<fn>"'
            elseif t == 'boolean' then return tostring(v)
            else return 'null' end
        end
        return __ser(__cap, 0)
