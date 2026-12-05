--
-- vis-commentary
--

local vis = _G.vis
local M = {}
local E = {}
local Gsub = string.gsub

local comments_repl = {
-- syntax = comment_line  OR  {L?=line, P?=prefix, S?=suffix}
-- You MUST have either a prefix or line, else its an error
  actionscript  = { L = '//' }
, ada           = { L = '--' }
, antlr         = { L = '//' }
, apdl          = { L = '!' }
, apl           = { L = '#' }
, applescript   = { L = '--' }
, asciidoc      = { L = '//' }
, asp           = { L = "'" }
, autoit        = { L = ';' }
, awk           = { L = '#' }
, b_lang        = { L = '//' }
, bash          = { L = '#' }
, batch         = { L = ':' }
, bibtex        = { L = '%' }
, boo           = { L = '#' }
, chuck         = { L = '//' }
, cmake         = { L = '#' }
, coffeescript  = { L = '#' }
, context       = { L = '%' }
, cpp           = { L = '//' }
, crystal       = { L = '#' }
, csharp        = { L = '//' }
, cuda          = { L = '//' }
, dart          = { L = '//' }
, desktop       = { L = '#' }
, dmd           = { L = '//' }
, dockerfile    = { L = '#' }
, dot           = { L = '//' }
, eiffel        = { L = '--' }
, elixir        = { L = '#' }
, erlang        = { L = '%' }
, faust         = { L = '//' }
, fennel        = { L = ';;' }
, fish          = { L = '#' }
, forth         = { L = [[\]] }
, fortran       = { L = '!' }
, fsharp        = { L = '//' }
, gap           = { L = '#' }
, gettext       = { L = '#' }
, gherkin       = { L = '#' }
, glsl          = { L = '//' }
, gnuplot       = { L = '#' }
, go            = { L = '//' }
, groovy        = { L = '//' }
, gtkrc         = { L = '#' }
, hare          = { L = '//' }
, haskell       = { L = '--' }
, icon          = { L = '#' }
, idl           = { L = '//' }
, inform        = { L = '!' }
, ini           = { L = '#' }
, Io            = { L = '#' }
, java          = { L = '//' }
, javascript    = { L = '//' }
, jsp           = { L = '//' }
, latex         = { L = '%' }
, ledger        = { L = '#' }
, less          = { L = '//' }
, lilypond      = { L = '%' }
, lisp          = { L = ';' }
, logtalk       = { L = '%' }
, makefile      = { L = '#' }
, matlab        = { L = '#' }
, moonscript    = { L = '--' }
, myrddin       = { L = '//' }
, nemerle       = { L = '//' }
, nsis          = { L = '#' }
, objective_c   = { L = '//' }
, pascal        = { L = '//' }
, perl          = { L = '#' }
, php           = { L = '//' }
, pico8         = { L = '//' }
, pike          = { L = '//' }
, pkgbuild      = { L = '#' }
, prolog        = { L = '%' }
, props         = { L = '#' }
, protobuf      = { L = '//' }
, ps            = { L = '%' }
, pure          = { L = '//' }
, python        = { L = '#' }
, rails         = { L = '#' }
, rc            = { L = '#' }
, rebol         = { L = ';' }
, rexx          = { L = '--' }
, rstats        = { L = '#' }
, troff         = { L = [[.\"]] }
, ruby          = { L = '#' }
, rust          = { L = '//' }
, sass          = { L = '//' }
, scala         = { L = '//' }
, scheme        = { L = ';' }
, sml           = { L = '(*)' }
, snobol4       = { L = '#' }
, sql           = { L = '#' }
, tcl           = { L = '#' }
, tex           = { L = '%' }
, toml          = { L = '#' }
, vala          = { L = '//' }
, vb            = { L = "'" }
, vbscript      = { L = "'" }
, verilog       = { L = '//' }
, vhdl          = { L = '--' }
, yaml          = { L = '#' }
, zig           = { L = '//' }
, nim           = { L = '#' }
, julia         = { L = '#' }
, rpmspec       = { L = '#' }

, rest          = { L='.. ' } -- TODO: L="..\n", but it would break indentation

, caml          = { P='(*', S='*)' }
, smalltalk     = { P='"', S='"'}
, django        = { P='{#',S='#}'}
, lua           = { L='--', P='--[[', S=']]'}
}
do local T = comments_repl
    local C = { P='/*',S='*/'}
        T.json      = C
        T.css       = C
        T.ansi_c    = C
        T.c         = C
    C = { P='<!--', S='-->'}
        T.wsf       = C
        T.xml       = C
        T.html      = C
        T.rhtml     = C
        T.markdown  = C
end
M.comments_repl = comments_repl

setmetatable(comments_repl, {
    __index = function (T, syntax)
      -- vis.lexers contains a commenting string that can be used, try that first
      if not (syntax and (vis.lexers or E).property)
      then return nil end
      local c = syntax and vis.lexers.property['scintillua.comment.' .. syntax]
      if not c then return nil end
      local P, S = c:match'^([^|]+)|(.+)'
      local R = P and {P=P,S=S} or {L=c}
      rawset(T, syntax, R)
      return R
    end
})


-- escape all magic characters with a '%'
local function esc(str)
    if not str then return "" end
    return (Gsub(str, '[[.+*?$^()%%%]-]', '%%%0'))
end

local function comment_line(lines, lnum, prefix, suffix)
    if suffix ~= "" then suffix = " " .. suffix end
    local indent, content = lines[lnum]:match("^(%s*)(.*)")
    lines[lnum] = indent .. prefix .. " " .. content .. suffix
end

local function uncomment_line(lines, lnum, prefix, suffix)
    if suffix~="" then suffix = esc(suffix) end
    local patt = "^(%s*)" .. esc(prefix) .. "%s?(.*)" .. suffix .. "$"
    lines[lnum] = Gsub(lines[lnum], patt, "%1%2")
end

local function is_comment(line, prefix)
    local s = line:find'%S'
    return s and (prefix == line:sub(s, s + #prefix - 1)) or false
end

local function toggle_line_comment(lines, lnum, prefix, suffix)
    local line = lines and lines[lnum]
    if not line then return end
    if line:find"^%s*$" then return end -- ignore empty lines
    -- is comment, so uncomment
    local iscomment = is_comment(line, prefix)
    local Toggle = iscomment and uncomment_line or comment_line
    Toggle(lines, lnum, prefix, suffix)
    return iscomment
end

-- if one line inside the block is not a comment, comment the block.
-- only uncomment, if every single line is comment.
local function block_comment(lines, line_start, line_end, prefix, suffix)
    local modify_line = uncomment_line
    for i=line_start,line_end do
        local line = lines[i]
        if line:find"%S" and not is_comment(line, prefix) then
            modify_line = comment_line
            break
        end
    end

    for i=line_start,line_end do
        if lines[i]:find"%S" then
            modify_line(lines, i, prefix, suffix)
        end
    end
    return modify_line == comment_line
end

-- TODO: modes should be in vis-std.lua
local modes = {}
for k,v in pairs( vis.modes ) do
    modes[k], modes[v] = v, k
end


-- I don't like this name, because it comments a section not a block
local function BlocksOperator -- pos: natural
(   file -- FILE
,   range -- RANGE
,   pos -- cardinal
)
    local comment = comments_repl[vis.win.syntax]
    if not comment then return pos end
    local prefix, suffix = comment.P or comment.L, comment.S
    local cursor = range.start

    if modes[vis.mode]=="VISUAL_LINE" or suffix==nil then
        -- match range position to its line[] position
        -- block_comment only comments lines, not ranges.
        local iter = {file:lines_iterator()}
        local cpos, line_start = 0, 1
            for line in table.unpack(iter) do
                cpos = cpos + #line
                if cpos>range.start then break end
                cpos, line_start = cpos + 1, line_start + 1 -- newline added
            end
            local line_end = line_start
            for line in table.unpack(iter) do
                cpos = cpos + #line
                if cpos>range.finish then break end
                cpos, line_end = cpos + 1, line_end + 1
            end

        if comment.L then prefix, suffix = comment.L, '' end
        if block_comment(file.lines, line_start, line_end, prefix, suffix or '') then
            return cursor + #prefix
        end
    elseif suffix and prefix then
        if -- selection starts with a comment/prefix, uncomment
            file:content(range.start, #prefix)==prefix
            and -- must end with suffix
            file:content(range.finish-#suffix, #suffix)==suffix
        then -- uncomment
            file:delete(range.finish-#suffix, #suffix) -- erase suffix
            file:delete(range.start, #prefix) -- erase prefix
        else -- comment
            file:insert(range.finish, suffix) -- append
            file:insert(range.start, prefix) -- prepend
            return cursor + #prefix
        end
    else
        vis:message(
            string.format('ERROR: vis-commentary: syntax: %s, prefix: %s suffix: %s'
                , comment, prefix, suffix
        )   )
    end

    return cursor
end

local function CommentCurrentLine()
    local win = vis.win if not win then return end
    local comment = comments_repl[win.syntax]
    if not comment then return end
    local prefix, suffix = comment.L or comment.P, comment.S if comment.L then
        suffix = nil
    end

    local lines = win.file.lines
    for sel in win:selections_iterator() do
        local lnum = sel.line
        local column = sel.col
        local curpos = #prefix+1
        if toggle_line_comment(lines, lnum, prefix, suffix or '') then -- uncommented
            curpos = -curpos
        end
        curpos = column + curpos
        sel:to(lnum, curpos<0 and 0 or curpos) -- restore cursor position
    end

    win:draw()
end

function M.MapBlocks(
    key -- string|nil --
)
    key = key or 'gc'
    vis:operator_new(key, BlocksOperator, "Toggle comment on selected lines")
end

function M.MapLine(
    key -- string|nil --
)
    vis:map(
        vis.modes.NORMAL, key or "gcc", CommentCurrentLine
        , "Toggle comment on a the current line"
    )
end

-- Setup bindings to the default
function M.SetDefaults() M.MapBlocks() M.MapLine() end

return setmetatable(M, {__call = M.SetDefaults})