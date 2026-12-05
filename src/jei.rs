//! The Spawner Modification category for Sunrise's built-in JEI.

#![cfg(feature = "jei")]

use crate::modifiers::{self, Lang};
use crate::stats::SPAWNER;
use ::jei::api::{
    CatalystRegistration, CategoryRegistration, FocusGroup, JeiPlugin, RecipeCategory,
    RecipeIngredientRole, RecipeLayoutBuilder, RecipeRegistration, RecipeSlot, RecipeTypeId,
    RegisteredRecipe, TypedIngredient,
};
use mod_api::*;
use std::sync::Arc;

const WIDTH: i32 = 169;
const HEIGHT: i32 = 75;

struct SpawnerPlugin(ItemStack);

pub(crate) fn register(host: &dyn ClientHost, event: &mut ::jei::RegisterJeiPluginsEvent) {
    if let Some(spawner) = stack(host, SPAWNER) {
        event.register(Arc::new(SpawnerPlugin(spawner)));
    }
}

struct SpawnerCategory;

struct SpawnerRecipe {
    main: Vec<ItemStack>,
    off: Option<Vec<ItemStack>>,
    spawner: ItemStack,
    main_hint: Text,
    off_hint: Vec<Text>,
    spawner_hint: Text,
    stats: Vec<StatLine>,
}

struct StatLine {
    text: String,
    width: f32,
    y: f32,
    tooltip: Vec<Text>,
}

impl JeiPlugin for SpawnerPlugin {
    fn plugin_uid(&self) -> String {
        "apothic_spawners:jei_plugin".into()
    }

    fn register_categories(&self, registration: &mut CategoryRegistration) {
        registration.add_category(Arc::new(SpawnerCategory));
        registration.add_category(Arc::new(InfoCategory));
    }

    fn register_recipe_catalysts(&self, registration: &mut CatalystRegistration) {
        registration.add_item_catalyst(SpawnerCategory.recipe_type(), self.0.clone());
    }

    fn register_recipes(&self, host: &dyn ClientHost, registration: &mut RecipeRegistration) {
        info_pages(host, self.0.clone(), registration);
        let lang = Lang::of(host);
        let hint = |key: &str, english: &str| {
            lang.get(&format!("misc.apothic_spawners.{key}"))
                .unwrap_or_else(|| english.into())
        };
        let ingredients = |json: &str| {
            modifiers::ingredient_items(host, json)
                .iter()
                .filter_map(|id| stack(host, id))
                .collect()
        };

        for modifier in modifiers::all(host).iter() {
            let mut off_hint = vec![Text::literal(hint("offhand", "Held in Off Hand"))];
            if !modifier.consumes_offhand() {
                off_hint.push(Text::literal(hint(
                    "not_consumed",
                    "This item is not consumed",
                )));
            }

            let top = 39.0 - (modifier.changes.len() as f32 * 11.0 / 2.0).floor();
            let stats = modifier
                .changes
                .iter()
                .enumerate()
                .map(|(i, change)| {
                    let text = modifiers::stat_message(&lang, change);
                    StatLine {
                        width: host.text_width(&Text::literal(text.clone())) as f32,
                        text,
                        y: top + i as f32 * 11.0,
                        tooltip: modifiers::stat_tip(&lang, change)
                            .into_iter()
                            .map(Text::literal)
                            .collect(),
                    }
                })
                .collect();

            registration.add_recipe_with_id(
                SpawnerCategory.recipe_type(),
                &modifier.id,
                SpawnerRecipe {
                    main: ingredients(&modifier.main),
                    off: modifier.off.as_deref().map(ingredients),
                    spawner: self.0.clone(),
                    main_hint: Text::literal(hint("mainhand", "Held in Main Hand")),
                    off_hint,
                    spawner_hint: Text::literal(hint("rclick_spawner", "Right-Click the Spawner")),
                    stats,
                },
            );
        }
    }
}

fn stack(host: &dyn ClientHost, id: &str) -> Option<ItemStack> {
    ItemStack::new(host.item_key(&Identifier::parse(id).ok()?)?, 1)
}

impl RecipeCategory for SpawnerCategory {
    fn recipe_type(&self) -> RecipeTypeId {
        RecipeTypeId::new(modifiers::RECIPE_TYPE)
    }

    fn title(&self) -> Text {
        Text::translate("title.apothic_spawners.spawner", Vec::new())
    }

    fn width(&self) -> i32 {
        WIDTH
    }
    fn height(&self) -> i32 {
        HEIGHT
    }
    fn needs_recipe_border(&self) -> bool {
        false
    }

    fn set_recipe(
        &self,
        layout: &mut RecipeLayoutBuilder,
        recipe: &RegisteredRecipe,
        _focuses: &FocusGroup,
    ) {
        let Some(recipe) = recipe.downcast_ref::<SpawnerRecipe>() else {
            return;
        };
        layout
            .add_input_slot(11, 11)
            .set_background(false)
            .add_item_stacks(recipe.main.iter().cloned());
        if let Some(off) = &recipe.off {
            // JEI indexes only Input slots for per-recipe usage lookup.
            layout
                .add_input_slot(11, 48)
                .set_background(false)
                .add_item_stacks(off.iter().cloned());
        }
        layout
            .add_slot(RecipeIngredientRole::Catalyst, 31, 29)
            .set_background(false)
            .add_item_stack(recipe.spawner.clone())
            .add_tooltip_line(recipe.spawner_hint.clone());
    }

    fn draw(
        &self,
        recipe: &RegisteredRecipe,
        slots: &[RecipeSlot],
        draw: &mut dyn DrawContext,
        [x, y]: [f32; 2],
        mouse: [f32; 2],
        gui_ticks: i32,
    ) {
        let Some(card) = recipe.downcast_ref::<SpawnerRecipe>() else {
            return;
        };
        let (w, h) = (WIDTH as f32, HEIGHT as f32);
        draw.sprite(
            "apothic_spawners:gui/spawner_jei",
            [0.0, 0.0, w, h],
            [x, y, w, h],
            None,
        );
        // Built-in JEI calls this after painting slots. Draw the items over our card art.
        for slot in slots {
            if let Some(TypedIngredient::Item(stack)) =
                slot.displayed_at(gui_ticks.max(0) as usize / 20)
            {
                draw.item_stack(stack, [x + slot.x as f32, y + slot.y as f32], 16.0);
            }
        }
        for line in &card.stats {
            draw.text(
                &line.text,
                [x + 168.0 - line.width, y + line.y],
                0xff404040,
                false,
            );
        }
        // This build exposes category tooltips but does not draw them itself.
        let tooltip = self.tooltip(recipe, slots, mouse);
        if !tooltip.is_empty() {
            let _ = draw.gui_tooltip(&tooltip, [x + mouse[0], y + mouse[1]]);
        }
    }

    fn tooltip(
        &self,
        recipe: &RegisteredRecipe,
        _slots: &[RecipeSlot],
        [x, y]: [f32; 2],
    ) -> Vec<Text> {
        let Some(recipe) = recipe.downcast_ref::<SpawnerRecipe>() else {
            return Vec::new();
        };
        if (0.0..9.0).contains(&x) {
            if (13.0..25.0).contains(&y) {
                return vec![recipe.main_hint.clone()];
            }
            if recipe.off.is_some() && (50.0..62.0).contains(&y) {
                return recipe.off_hint.clone();
            }
        }
        recipe
            .stats
            .iter()
            .find(|line| {
                (168.0 - line.width..168.0).contains(&x)
                    && (line.y - 1.0..line.y + 9.0).contains(&y)
            })
            .map_or_else(Vec::new, |line| line.tooltip.clone())
    }
}

/// `addIngredientInfo`'s pages: the item at the top, the text wrapped under it.
struct InfoCategory;

struct InfoPage {
    item: ItemStack,
    lines: Vec<String>,
}

const INFO_WIDTH: i32 = 160;
const INFO_HEIGHT: i32 = 125;

fn info_pages(host: &dyn ClientHost, spawner: ItemStack, registration: &mut RecipeRegistration) {
    let Some(info) = crate::info::current() else { return };
    let wrap = |text: &str| -> Vec<String> {
        let width = |s: &str| host.text_width(&Text::literal(s.to_owned())) as i32;
        let mut lines = Vec::new();
        for paragraph in text.split('\n') {
            let mut line = String::new();
            for word in paragraph.split(' ') {
                let next = if line.is_empty() { word.to_owned() } else { format!("{line} {word}") };
                if !line.is_empty() && width(&next) > INFO_WIDTH {
                    lines.push(std::mem::replace(&mut line, word.to_owned()));
                } else {
                    line = next;
                }
            }
            lines.push(line);
        }
        lines
    };
    if let Some(text) = &info.spawner {
        registration.add_recipe_with_id(
            InfoCategory.recipe_type(),
            "apothic_spawners:information/spawner",
            InfoPage { item: spawner, lines: wrap(text) },
        );
    }
    if let Some(text) = &info.capturing {
        let lines = wrap(text);
        for key in host.item_keys() {
            let Some(id) = key.id(host) else { continue };
            if !id.ends_with("_spawn_egg") {
                continue;
            }
            let Some(item) = stack(host, id) else { continue };
            let page = format!("apothic_spawners:information/{}", id.replace(':', "/"));
            registration.add_recipe_with_id(InfoCategory.recipe_type(), &page, InfoPage { item, lines: lines.clone() });
        }
    }
}

impl RecipeCategory for InfoCategory {
    fn recipe_type(&self) -> RecipeTypeId {
        RecipeTypeId::new("apothic_spawners:information")
    }

    fn title(&self) -> Text {
        Text::translate("gui.jei.category.itemInformation", Vec::new())
    }

    fn width(&self) -> i32 {
        INFO_WIDTH
    }
    fn height(&self) -> i32 {
        INFO_HEIGHT
    }

    fn set_recipe(&self, layout: &mut RecipeLayoutBuilder, recipe: &RegisteredRecipe, _focuses: &FocusGroup) {
        let Some(page) = recipe.downcast_ref::<InfoPage>() else { return };
        layout.add_input_slot(INFO_WIDTH / 2 - 8, 0).add_item_stack(page.item.clone());
    }

    fn draw(
        &self,
        recipe: &RegisteredRecipe,
        _slots: &[RecipeSlot],
        draw: &mut dyn DrawContext,
        [x, y]: [f32; 2],
        _mouse: [f32; 2],
        _gui_ticks: i32,
    ) {
        let Some(page) = recipe.downcast_ref::<InfoPage>() else { return };
        for (i, line) in page.lines.iter().enumerate() {
            draw.text(line, [x, y + 24.0 + i as f32 * 10.0], 0xFF40_4040, false);
        }
    }
}
