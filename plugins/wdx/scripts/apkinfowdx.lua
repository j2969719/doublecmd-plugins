-- requires aapt

local cmd = "aapt"

local output_cache = ''
local last_filename = ''
local lang = os.getenv("LANG"):match("[^_]+")

local fields = {
  {"Label",                  8},
  {"Label (" .. lang .. ")", 8},
  {"Package name",           8},
  {"Version",                8},
  {"Install Location",       8},
  {"Uses Permissions",       8},
  {"Locales",                8},
  {"Supports Screens",       8},
  {"Supports Resolutions",   8},
  {"Native Code",            8},
  {"Minimal SDK",            8},
  {"Target SDK",             8},
}

local magick = {
  ["Label"] = function()
    return output_cache:match("application%-label:'([^']+)")
  end,
  ["Label (" .. lang .. ")"] = function()
    return output_cache:match("application%-label%-" .. lang .. ":'([^']+)")
  end,
  ["Package name"] = function()
    return output_cache:match("package: name='([^']+)")
  end,
  ["Version"] = function()
    return output_cache:match("%sversionName='([^']+)")
  end,
  ["Install Location"] = function()
    return output_cache:match("install%-location:'([^']+)")
  end,
  ["Uses Permissions"] = function()
    local result = ''
    for permission in output_cache:gmatch("\nuses%-permission: name='([^']+)") do
      if result ~= '' then
        result = result .. '\n' .. permission
      else
        result = permission
      end
    end
    return result
  end,
  ["Locales"] = function()
    local result = output_cache:match("locales: ([^\n]+)")
    if result then
      result = result:gsub("'%-%-_%-%-' ", ""):gsub("' '", ", "):gsub("'", "")
    end
    return result
  end,
  ["Supports Screens"] = function()
    local result =  output_cache:match("supports%-screens: ([^\n]+)")
    if result then
      result = result:gsub("' '", ", "):gsub("'", "")
    end
    return result
  end,
  ["Supports Resolutions"] = function()
    local result = output_cache:match("densities: ([^\n]+)")
    if result then
      result = result:gsub("'(%d+)' '(%d+)'", "%1x%2")
    end
    return result
  end,
  ["Native Code"] = function()
    return output_cache:match("native%-code:([^\n]+)")
  end,
  ["Minimal SDK"] = function()
    return output_cache:match("sdkVersion:'([^']+)")
  end,
  ["Target SDK"] = function()
    return output_cache:match("targetSdkVersion:'([^']+)")
  end,
}

function is_regular(filename)
  local faSysFile   = 0x00000004
  local faDirectory = 0x00000010
  local attr = SysUtils.FileGetAttr(filename)
  if attr < 0 then
    return false
  elseif math.floor(attr / faDirectory) % 2 ~= 0 then
    return false
  elseif SysUtils.PathDelim == '/' and math.floor(attr / faSysFile) % 2 ~= 0 then
    return false
  end
  return true
end

function ContentGetSupportedField(FieldIndex)
  if fields[FieldIndex + 1] ~= nil then
    return fields[FieldIndex + 1][1], '', fields[FieldIndex + 1][2] -- FieldName,Units,ft_string
  end
  return '', '', 0 -- ft_nomorefields
end

function ContentGetDetectString()
    return 'EXT="APK"' -- return detect string
end

function ContentGetValue(FileName, FieldIndex, UnitIndex, flags)
  if not is_regular(FileName) then
    return nil
  end
  if (last_filename ~= FileName) then
    _, output_cache = SysUtils.RunCommand(cmd, "dump", "badging", FileName)
    last_filename = FileName
  end
  if not output_cache then
    return nil
  end
  local get_value = magick[fields[FieldIndex + 1][1]]
  return get_value()
end