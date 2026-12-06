use sysinfo::{Gpus, System};

fn main() {
    let mut sys = System::new_all().expect("Fail");
    sys.refresh_all();
    let cpu = sys
        .cpus()
        .first()
        .expect("Failed to get cpu")
        .brand();

    let gpulist = Gpus::new_with_refreshed_list().expect("Failed to get GPU");
    let gpu = gpulist
        .first()
        .and_then(|g| g.model())
        .unwrap_or("Failed");
    let ram = (sys.total_memory() as f64 / 1_073_741_824.0).round();
    println!("{} | {} | {} GB", cpu, gpu, ram);
}

