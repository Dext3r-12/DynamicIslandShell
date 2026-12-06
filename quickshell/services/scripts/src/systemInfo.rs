use serde_json;
use sysinfo::{Gpus, System};

fn main() {
    // all system info
    let mut sys = System::new_all().expect("Fail");
    sys.refresh_all();

    // cpu
    let cpu = sys
        .cpus()
        .first()
        .expect("Failed to get cpu")
        .brand()
        .replace("(R)", "")
        .replace("CPU", "")
        .replace(" @ ", "")
        .replace("(TM)", "");

    // gpu
    let gpulist = Gpus::new_with_refreshed_list().expect("Failed to get GPU");
    let gpu = gpulist
        .first()
        .and_then(|g| g.model())
        .unwrap_or("Failed")
        .split_once('[')
        .and_then(|(_, rest)| rest.strip_suffix(']'));

    // ram
    let ram = (sys.total_memory() as f64 / 1_073_741_824.0).round();

    let output = serde_json::json!({
        "cpu": cpu,
        "gpu": gpu,
        "ram": ram,
    });
    println!("{output}");
}

