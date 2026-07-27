set script_dir [file dirname [file normalize [info script]]]
set project_root [file normalize [file join $script_dir ..]]

if {[info exists ::env(FPGA_PART)]} {
    set fpga_part $::env(FPGA_PART)
} else {
    # Kria KV260 SOM: XCK26-SFVC784-2LV-C
    set fpga_part "xck26-sfvc784-2lv-c"
}

create_project cpu8_kv260 $project_root -part $fpga_part -force
set_property target_language Verilog [current_project]
set_property simulator_language Mixed [current_project]

add_files -norecurse [list \
    [file join $project_root rtl cpu8_pkg.sv] \
    [file join $project_root rtl cpu8_alu.sv] \
    [file join $project_root rtl cpu8_program_rom.sv] \
    [file join $project_root rtl cpu8_data_ram.sv] \
    [file join $project_root rtl cpu8_core.sv] \
    [file join $project_root rtl cpu8_top_kv260.sv]]

add_files -fileset sim_1 -norecurse [file join $project_root sim tb_cpu8_core.sv]
add_files -fileset constrs_1 -norecurse [file join $project_root constraints kv260_cpu8.xdc]
add_files -norecurse [file join $project_root programs demo_cpu8.mem]
set_property FILE_TYPE {Memory Initialization Files} [get_files demo_cpu8.mem]

set_property top cpu8_top_kv260 [get_filesets sources_1]
set_property top tb_cpu8_core [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "Created CPU8 KV260 project at [file join $project_root cpu8_kv260.xpr]"
puts "Target part: $fpga_part"
