use std::cell::RefCell;

use phasetida_core::BufferWithCursor;

const BUFFER_SIZE: usize = 32768;

thread_local! {
    static CHART: RefCell<Option<phasetida_core::Chart>> = const { RefCell::new(None) };
    static BUFFER: RefCell<BufferWrapper> = const { RefCell::new(BufferWrapper { buffer: [0u8; BUFFER_SIZE], cursor: 0 }) };
}

#[flutter_rust_bridge::frb(sync)]
pub fn greet(name: String) -> String {
    format!("Hello, {name}!")
}

#[flutter_rust_bridge::frb(sync)]
pub fn load_level(json: String, recalculate: bool) -> Result<(f64, f64, i32, u32, u32), String> {
    phasetida_core::clear_states();
    let mut chart = phasetida_core::parse_chart_json(&json).map_err(|it| it.to_string())?;
    let metadata = phasetida_core::init_states(&mut chart)
        .map(|it| {
            (
                it.length_in_second,
                it.offset,
                it.format_version,
                it.lines,
                it.block_areas,
            )
        })
        .map_err(|it| it.to_string());
    CHART.set(Some(chart));
    if recalculate {
        phasetida_core::recalculate_floor_position();
    }
    metadata
}

#[flutter_rust_bridge::frb(sync)]
pub fn tick_lines(time_in_second: f64, delta_time_in_second: f64, auto: bool, ignore_block_area: bool) -> [u8; 32768] {
    phasetida_core::tick_all(time_in_second, delta_time_in_second, auto, ignore_block_area);
    BUFFER.with_borrow_mut(|it| {
        it.cursor = 0;
        phasetida_core::process_state_to_drawable(it);
        it.buffer
    })
}

#[flutter_rust_bridge::frb(sync)]
pub fn set_world_size(width: f64, height: f64) {
    CHART.with_borrow(|it| {
        if let Some(chart) = it {
            phasetida_core::init_world_rect_with_block_area_update(chart, width, height);
        } else {
            phasetida_core::init_world_rect(width, height);
        }
    });
}

#[flutter_rust_bridge::frb(sync)]
pub fn touch_action(state: u8, id: u8, x: f32, y: f32) {
    let id = id as usize;
    match state {
        0 => phasetida_core::set_touch_down(id, x, y),
        1 => phasetida_core::set_touch_move(id, x, y),
        2 => phasetida_core::set_touch_up(id),
        _ => {}
    };
}

#[flutter_rust_bridge::frb(sync)]
pub fn load_image_offset(
    hold_head_height: f64,
    hold_head_highlight_height: f64,
    hold_end_height: f64,
    hold_end_highlight_height: f64,
) {
    phasetida_core::load_image_offset(
        hold_head_height,
        hold_head_highlight_height,
        hold_end_height,
        hold_end_highlight_height,
    );
}

#[flutter_rust_bridge::frb(sync)]
pub fn get_buffer_size() -> usize {
    BUFFER_SIZE
}

#[flutter_rust_bridge::frb(sync)]
pub fn reset_note_state(before_time_in_second: f64) {
    phasetida_core::reset_note_state(before_time_in_second);
}

#[flutter_rust_bridge::frb(sync)]
pub fn reset_touch_state() {
    phasetida_core::clear_touch();
}

#[flutter_rust_bridge::frb(sync)]
pub fn clear_states() {
    phasetida_core::clear_states();
}

#[flutter_rust_bridge::frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

struct BufferWrapper {
    buffer: [u8; BUFFER_SIZE],
    cursor: usize,
}

impl BufferWithCursor for BufferWrapper {
    fn write(&mut self, slice: &[u8]) {
        self.buffer[self.cursor..self.cursor + slice.len()].copy_from_slice(slice);
        self.cursor += slice.len();
    }

    fn cursor(&self) -> usize {
        self.cursor
    }
}
