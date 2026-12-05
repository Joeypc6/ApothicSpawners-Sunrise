//! JEI's information pages for the spawner and the spawn eggs (`SpawnerJEIPlugin.registerRecipes`'s
//! `addIngredientInfo`): their text needs the server's Silk Touch level and Capturing rate, which the server sends
//! on login and on every datapack sync.

use mod_api::*;
use std::sync::Mutex;

const CHANNEL: &str = "apothic_spawners:recipe_info";

/// The pages' text, from the last values the server sent.
#[derive(Clone, Default, PartialEq, Eq)]
pub(crate) struct Info {
    pub spawner: Option<String>,
    pub capturing: Option<String>,
}

static INFO: Mutex<Option<Info>> = Mutex::new(None);

/// The text JEI shows now (`None` before the server has sent it).
pub(crate) fn current() -> Option<Info> {
    INFO.lock().unwrap_or_else(|e| e.into_inner()).clone()
}

pub(crate) fn register_payload(registrar: &mut dyn Registrar) {
    registrar
        .payload_handlers()
        .registrar("1")
        .optional()
        .play_to_client(PayloadId(CHANNEL.into()), Some(std::sync::Arc::new(FromServer)));
}

pub(crate) fn send(host: &mut dyn ServerHost, player: PlayerRef) {
    let silk_level = crate::config::get(host).silk_level as i8;
    let rate = crate::mobs::capturing_rate(host).to_le_bytes();
    let _ = player.send_payload(
        host,
        &PayloadId(CHANNEL.into()),
        PayloadBytes(vec![silk_level as u8, rate[0], rate[1], rate[2], rate[3]]),
    );
}

struct FromServer;

impl IPayloadHandler for FromServer {
    fn handle(&self, payload: PayloadBytes, cx: &mut dyn IPayloadContext) -> Result<(), PayloadHandleError> {
        let [silk, a, b, c, d] = payload.0.as_slice() else { return Ok(()) };
        let host = cx.client_host().map_err(|e| PayloadHandleError::Failed(format!("{e:?}")))?;
        let silk = *silk as i8;
        let rate = f32::from_le_bytes([*a, *b, *c, *d]);
        crate::debug(&format!("client info: silk {silk} rate {rate}"));
        if silk >= -1 && rate.is_finite() {
            show(&*host, silk, rate);
        }
        Ok(())
    }
}

fn show(host: &dyn ClientHost, silk: i8, rate: f32) {
    let translate = |key: &str, fallback: &str| host.translate(key).unwrap_or_else(|| fallback.to_owned());
    let enchantments = host.enchantments();
    let spawner = match silk {
        -1 => Some(translate(
            "info.apothic_spawners.spawner.no_silk",
            "Spawners may be modified with various items, but collection with Silk Touch is currently disabled.",
        )),
        0 => Some(translate(
            "info.apothic_spawners.spawner.always_drop",
            "Spawners may be modified with various items, and will always drop when broken.",
        )),
        _ => enchantments.iter().find(|e| e.id == "minecraft:silk_touch").map(|silk_touch| {
            let name = host.text_string(&silk_touch.description);
            let rank = translate(&format!("enchantment.level.{silk}"), &silk.to_string());
            translate("info.apothic_spawners.spawner", "Spawners may be modified with various items, and can be collected with %s.")
                .replacen("%s", &format!("{name} {rank}"), 1)
        }),
    };
    let capturing = enchantments.iter().any(|e| e.id == crate::mobs::CAPTURING).then(|| {
        let percent = format!("{:.2}", rate * 100.0);
        let percent = percent.trim_end_matches('0').trim_end_matches('.');
        translate(
            "info.apothic_spawners.capturing",
            "The capturing enchantment gives monsters a chance to drop their spawn egg.\n\nDrop Rate: %s%% per level",
        )
        .replacen("%s", percent, 1)
        .replace("%%", "%")
        .replace("\\n", "\n")
    });
    let new = Some(Info { spawner, capturing });
    let mut shown = INFO.lock().unwrap_or_else(|e| e.into_inner());
    if *shown != new {
        *shown = new;
        drop(shown);
        rebuild(host);
    }
}

/// Leaving a world: the pages go until the next server sends its values.
pub(crate) fn clear() {
    let had = INFO.lock().unwrap_or_else(|e| e.into_inner()).take().is_some();
    if had {
        #[cfg(feature = "jei")]
        ::jei::gui::mark_needs_rebuild();
    }
}

fn rebuild(_host: &dyn ClientHost) {
    // Only builds with the jei feature link JEI; others must not name it.
    #[cfg(feature = "jei")]
    mod_api::if_installed!(_host, jei, {
        ::jei::gui::mark_needs_rebuild();
    });
}
