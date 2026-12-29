local _, addon = ...

-- Offsets are measured in the original, unfiltered ScrollBox coordinate system.
-- The input contains only nodes currently visible in Blizzard's expanded tree.
function addon.paginate(rows, capacity)
    local pages, offset, used = {}, 0, 0
    for i, row in ipairs(rows) do
        if row.height <= 0 or row.height > capacity then return nil end
        local needed = row.height
        local nextRow = rows[i + 1]
        if row.header and nextRow and not nextRow.header and needed + nextRow.height <= capacity then
            needed = needed + nextRow.height
        end
        if used == 0 or used + needed > capacity then
            pages[#pages + 1] = { offset = offset, first = i }
            used = 0
        end
        used = used + row.height
        offset = offset + row.height
        local page = pages[#pages]
        page.height, page.last = used, i
    end
    return pages
end
