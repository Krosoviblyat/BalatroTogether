return function(U,h)
    local V={};local D=BT.deck_choices
    local g=love.graphics

    function V.clear_preview()
        if V.preview then V.preview:remove() end
        V.preview=nil;V.preview_page=nil;V.preview_choice=nil
    end

    local function create_preview(page,key)
        if page=='cry_antimatter' then
            -- Guests can inspect host-approved backs even if their own profile has not unlocked them.
            local back=G.P_CENTERS[key]
            if back then return SMODS.create_sprite(0,0,G.CARD_W,G.CARD_H,G.ASSET_ATLAS[back.atlas or 'centers'],back.pos) end
        else
            local center=page=='cry_edeck_enh' and G.P_CENTERS[key] or G.P_CENTERS.c_base
            local card=Card(0,0,G.CARD_W,G.CARD_H,G.P_CARDS.S_A,center)
            card.no_ui=true
            -- Native tilt assumes the game canvas rather than this scaled menu.
            card.mouse_damping=1000000
            card.states.collide.can=false
            card.states.click.can=false
            card.states.hover.can=false
            card.states.drag.can=false
            if page=='cry_edeck_ed' then card:set_edition(key,true,true)
            elseif page=='cry_edeck_sl' then card:set_seal(key,true,true)
            elseif page=='cry_edeck_st' then SMODS.change_base(card,key,'Ace')
            elseif page=='cry_edeck_sk' then
                if key=='all' then
                    for _,sticker in pairs(SMODS.Stickers) do
                        if not sticker.no_edeck then card:add_sticker(sticker.key,true) end
                    end
                else card:add_sticker(key,true) end
            end
            return card
        end
    end

    local function draw_preview(current,key)
        if V.preview_page~=current.key or V.preview_choice~=key then
            V.clear_preview()
            V.preview_page=current.key;V.preview_choice=key
            if key and key~='random' then
                local ok,preview=pcall(create_preview,current.key,key)
                if ok then V.preview=preview end
            end
        end
        h.rect(939,245,263,322,h.panel)
        h.txt(current.multiple and 'DECK BACK PREVIEW' or 'CARD PREVIEW',954,264,24,h.muted,233,'center')
        if key then h.txt(D.name(current.key,key),954,302,28,h.ink,233,'center') end
        local object=V.preview
        if object then
            local transform=object.VT
            local scale=152/(transform.h*G.TILESCALE*G.TILESIZE)
            g.push('all')
            g.translate(1070,425)
            g.scale(scale)
            local unit=G.TILESCALE*G.TILESIZE
            g.translate(-(transform.x+transform.w/2)*unit,-(transform.y+transform.h/2)*unit)
            object:draw()
            g.pop()
        elseif key=='random' then
            h.txt('?',954,358,92,h.colors[1],233,'center')
            h.txt('Rolled when the run starts',954,522,18,h.muted,233,'center')
        else
            h.txt(key and 'Preview unavailable' or 'Hover over a deck to inspect it',955,415,20,h.muted,231,'center')
        end
    end
    function V.open(readonly)
        V.readonly=readonly==true;V.deck=V.readonly and BT.state.deck or BT.config.deck
        V.choices=V.readonly and BT.Session.copy(BT.state.setup_choices or {}) or BT.compat.run_choices(V.deck,(BT.config.deck_options or {})[V.deck])
        V.tab=nil;V.page=1;U.navigate('deck_options')
    end
    function V.back() V.clear_preview(); U.navigate(V.readonly and 'lobby' or 'host') end
    function V.draw(w,height)
        local pages=D.pages(V.deck,V.choices,V.readonly)
        h.backdrop(w,height,'MAKE IT YOUR DECK',BT.Session.deck_name(V.deck)..(V.readonly and ' / HOST SETTINGS' or ' / SHARED BY THE WHOLE PARTY'))
        local current=pages[1]
        for _,page in ipairs(pages) do if page.key==V.tab then current=page end end
        if not current then h.txt('This deck needs no extra choices.',80,230,32,h.ink,1100);h.button('BACK',80,690,1120,48,V.back);return end
        V.tab=current.key
        for i,page in ipairs(pages) do
            h.button(page.name,65,205+(i-1)*62,260,49,function() V.tab=page.key;V.page=1 end,page.key==current.key and h.colors[1] or h.muted)
        end
        h.txt(current.multiple and 'Choose the decks to combine. Each selected effect applies.' or 'Choose one. Every player starts with this setting.',355,198,25,h.muted,850)
        local pool=D.pool(current.key,V.readonly);local total=math.max(1,math.ceil(#pool/8));V.page=math.max(1,math.min(V.page,total))
        if #pool==0 then h.txt('No compatible decks unlocked yet.\nAntimatter follows your Cryptid gameset and deck unlocks.',355,280,28,h.muted,820) end
        local hovered,selected
        local mx,my=love.mouse.getPosition()
        local modal=U.modal
        mx=(mx-modal.x)/modal.scale;my=(my-modal.y)/modal.scale
        for index=(V.page-1)*8+1,math.min(V.page*8,#pool) do
            local entry=pool[index];local i=index-(V.page-1)*8-1;local x=355+(i%2)*288;local y=245+math.floor(i/2)*83
            if mx>=x and mx<=x+273 and my>=y and my<=y+55 then hovered=entry.key end
            local chosen=current.multiple and V.choices[current.key][entry.key] or V.choices[current.key]==entry.key
            if chosen and not selected then selected=entry.key end
            local name=D.name(current.key,entry.key)
            if V.readonly then
                h.rect(x,y,273,55,h.panel)
                h.txt(name,x+8,y+13,29,h.ink,257,'center')
            else
                h.button(name,x,y,273,55,function()
                    if current.multiple then V.choices[current.key][entry.key]=not V.choices[current.key][entry.key] or nil
                    else V.choices[current.key]=entry.key end
                end,chosen and h.colors[1] or h.muted)
            end
            if chosen then h.txt('SELECTED',x,y+58,16,h.colors[1],273,'center') end
        end
        draw_preview(current,hovered or (not current.multiple and V.choices[current.key]) or selected)
        h.button('<',355,590,65,37,function() V.page=V.page-1 end,h.muted,V.page>1)
        h.txt('PAGE '..V.page..' / '..total,430,597,22,h.muted,155,'center')
        h.button('>',595,590,65,37,function() V.page=V.page+1 end,h.muted,V.page<total)
        if current.multiple and not V.readonly then
            h.button('SELECT ALL',700,590,244,37,function() for _,entry in ipairs(pool) do V.choices[current.key][entry.key]=true end end,h.colors[3])
            h.button('CLEAR',958,590,244,37,function() V.choices[current.key]={} end,h.muted)
        end
        h.txt(D.summary(V.deck,V.choices,V.readonly),65,644,22,h.colors[1],1137,'center')
        if V.readonly then h.button('BACK TO TABLE',65,693,1137,48,V.back)
        else
            h.button('USE THESE CHOICES',355,693,562,48,function()
                BT.config.deck_options=BT.config.deck_options or {}
                BT.config.deck_options[V.deck]=D.normalize(V.deck,V.choices);BT.persist();V.back()
            end)
            h.button('CANCEL',932,693,270,48,V.back,h.muted)
        end
    end
    return V
end
