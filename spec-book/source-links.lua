-- Presentation-only source context. No status or requirement inference.
local function normalized(path)
  local parts = {}
  path = path:gsub("%%(%x%x)", function(x) return string.char(tonumber(x,16)) end)
  for part in path:gmatch("[^/]+") do
    if part == ".." then
      if #parts == 0 then return nil end
      table.remove(parts)
    elseif part ~= "." then table.insert(parts,part) end
  end
  return table.concat(parts,"/")
end

function Pandoc(doc)
  local function str(x) return pandoc.utils.stringify(x) end
  local source = doc.meta.source_path and str(doc.meta.source_path)
  local directory = source and source:match("^(.*)/") or ""
  local pages, assets, known = doc.meta.source_pages, doc.meta.source_assets, doc.meta.repository_files
  local requests = {}
  local function outside(target,binding)
    local key=(source or "presentation").."::"..target
    local page=str(doc.meta.request_key):gsub("[^%w%-]","-"):lower()
    local id="external-"..page.."-"..tostring(#requests+1)
    local record={kind="external",key=key,id=id,locator=target,
      note="Outside this repository. The path is not traversed, copied, or validated. This relationship does not create a build or freshness dependency."}
    if binding then
      record.note=str(binding.note)
      if binding.url then record.url=str(binding.url) end
    end
    table.insert(requests,record)
    return "external-references.html#"..id
  end
  local function resolve(target)
    return normalized(target:sub(1,1)=="/" and target:sub(2) or directory.."/"..target)
  end
  local function external(target)
    if target:match("^[%w+.-]+:") then
      if target:match("^[Ff][Ii][Ll][Ee]:") or target:match("^[Jj][Aa][Vv][Aa][Ss][Cc][Rr][Ii][Pp][Tt]:") then
        assert(false,"Active or machine-local source URL is not permitted: "..target)
      end
      return true
    end
    return target:match("^//") ~= nil
  end
  local function reference(path, locator, kind)
    assert(known[path],"Unmapped repository reference in "..(source or "presentation")..": "..path)
    table.insert(requests,{path=path,locator=locator,kind=kind})
    return str(known[path])
  end
  local loaded=false
  doc = doc:walk({Div=function(div)
    if div.classes:includes("spec-source") then
      if source and not loaded then
        loaded=true
        -- Pandoc parses only the selected staged Markdown as text. Quarto must
        -- not interpret owner shortcodes, YAML, or code as build instructions.
        local file=assert(io.open(str(doc.meta.source_snapshot_root).."/"..assert(normalized(source)),"r"))
        local text=file:read("*a"); file:close()
        div.content=pandoc.read(text,"markdown-yaml_metadata_block").blocks
      end
      return div:walk({
        RawBlock=function(x) return pandoc.CodeBlock(x.text,pandoc.Attr("",{x.format})) end,
        RawInline=function(x) return pandoc.Code(x.text) end,
        CodeBlock=function(x)
          if x.classes:includes("mermaid") or x.classes:includes("dot") then x.classes={"text"} end
          return x
        end
      })
    end
    return div
  end})
  doc = doc:walk({
    Header=function(h) if source then h.level=math.min(h.level+1,6) end; return h end,
    Link=function(link)
      local target=link.target
      if external(target) or target:match("^#") or target:match("^sources/") then return link end
      local binding=doc.meta.external_references and doc.meta.external_references[(source or "").."::"..target]
      if binding then
        link.target=outside(target,binding)
        link.title="Declared external source; not bundled or validated"
        return link
      end
      local path,suffix=target:match("^([^#?]*)(.*)$")
      if path=="" then return link end
      local resolved=resolve(path)
      if not resolved then
        link.target=outside(target,nil)
        link.title="External relationship; source is unassessed and not required to build this book"
        return link
      end
      if pages[resolved] then link.target=str(pages[resolved])..suffix
      elseif pages[resolved.."/README.md"] then link.target=str(pages[resolved.."/README.md"])..suffix
      elseif not source then return link
      else
        link.target=reference(resolved,suffix,"source")
        link.title="Exact repository source snapshot (outside specification chapters); locator: "..suffix
      end
      return link
    end,
    Image=function(image)
      if external(image.src) or image.src:match("^sources/") then return image end
      local path,suffix=image.src:match("^([^#?]*)(.*)$")
      local resolved=resolve(path)
      if not resolved then return pandoc.Link(image.caption,outside(image.src,nil),"External image reference; not bundled") end
      image.src=assets[resolved] and str(assets[resolved])..suffix or reference(resolved,suffix,"image")
      return image
    end
  })
  if #requests>0 then
    local key=str(doc.meta.request_key):gsub("[^%w%-]","-")
    local file=assert(io.open(str(doc.meta.reference_requests_dir).."/"..key..".json","w"))
    file:write(pandoc.json.encode(requests)); file:close()
  end
  return doc
end
