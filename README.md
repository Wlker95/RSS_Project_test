# RSS Jaco: sensor-based arm control

Build a ROS 2 application that turns sensor measurements into movements of a
Kinova Jaco `j2n6s300` arm. Students choose one of three tracks and can begin
without access to the physical arm.

## Choose a project track

| Track | Acquisition and interpretation | Shared outcome |
| --- | --- | --- |
| A: sensors | Connect sensors to a microcontroller, acquire/process measurements, and map them to commands | Control the arm through ROS 2 and MoveIt |
| B: hand gestures | Acquire/stream RGB images, detect a hand, and interpret gestures | Control the arm through ROS 2 and MoveIt |
| C: voice commands | Acquire microphone audio through a microcontroller, process audio, and recognize spoken commands | Control the arm through ROS 2 and MoveIt |

Read the [project tracks](docs/PROJECT_TRACKS.md) for workflows, milestones, and
the distinction between microcontroller camera acquisition and a laptop camera.
The repository supplies the robot backends and a small input-to-MoveIt example;
teams implement their acquisition, recognition, and command-mapping components.

## Start here

1. Read the [student guide](docs/STUDENT_GUIDE.md) to understand the modes and ROS interfaces.
2. Launch **RViz with fake hardware** and plan/execute an arm movement.
3. Follow the [development workflow](docs/DEVELOPMENT.md) for live Python edits.
4. Try the shared [input-to-motion exercise](docs/SENSOR_EXERCISE.md).
5. Develop the acquisition and interpretation pipeline for your chosen track.
6. Use Gazebo when the project needs physics or simulated sensors.

| Mode | Compose file | Robot count |
| --- | --- | --- |
| RViz + fake hardware | `compose.fake.yaml` | `JACO_ROBOTS=1` or `2` |
| Gazebo Classic + RViz | `compose.gazebo.yaml` | `JACO_ROBOTS=1` or `2` |
| Physical arm (later lab stage) | `compose.yaml` / `bringup.sh` | Separate laboratory procedure |

Fake and Gazebo images contain simulation packages only. A plain image run also
defaults to fake hardware; physical-arm support has a separate image target.

The software baseline is ROS 2 Humble on Ubuntu 22.04 in Docker, initially for
Linux x86_64 desktops with X11/Xwayland and `/dev/dri` graphics access.

## Choose one or two robots

The student launch has a `robots` flag. In a sourced ROS workspace:

```bash
ros2 launch jaco_student_bringup student.launch.py robots:=1 backend:=fake
# Or load both arms in the shared planning scene:
ros2 launch jaco_student_bringup student.launch.py robots:=2 backend:=fake
```

Use `backend:=gazebo` for physics simulation. For headless testing, add
`rviz:=false` and, for Gazebo, `gui:=false`. Run one selected stack at a time.

Docker uses the same selector through `JACO_ROBOTS`. After building the image
and preparing display access, choose one startup command:

```bash
JACO_ROBOTS=1 docker compose -f compose.fake.yaml up
# Or:
JACO_ROBOTS=2 docker compose -f compose.fake.yaml up
```

The default is one robot. Specify the value each time you start the stack, or
export it in your terminal. Stop the previous stack before switching count or
backend. Use `compose.gazebo.yaml` with either value for Gazebo. The existing
`compose.dual-fake.yaml` and `compose.dual-gazebo.yaml` remain fixed-two shortcuts.

`robots:=1` loads one robot with planning group `arm`; `robots:=2` loads both
with `left_arm`, `right_arm`, and `both_arms`. Selecting just `left_arm` within
a two-robot scene controls that arm while retaining the other in the scene.

## Project stages

All three tracks can control a left Jaco, a right Jaco, or both together in one
stack. Start with the [two-robot guide](docs/TWO_ROBOTS.md) for the dual RViz and
Gazebo launches, robot selection, and coordinated execution.

Students develop and demonstrate projects with fake hardware or simulation.
Selected best-performing projects may later test on the physical arms under the
laboratory procedure. Hardware launches are retained for that later stage.

## Quick start: fake hardware

From this repository's root:

```bash
docker compose -f compose.fake.yaml build
./docker/prepare-display.sh
JACO_ROBOTS=1 docker compose -f compose.fake.yaml up
```

In RViz, select the **arm** planning group, choose a goal, click **Plan**, inspect
the planned trajectory, then click **Execute**. Fake hardware provides ideal
joint feedback; RViz displays the result without a physics simulator.

Stop with Ctrl+C, then `docker compose -f compose.fake.yaml down`.

## Gazebo

The Gazebo image builds directly from the repository; no prebuilt local base
image, hardware driver, or vendor SDK libraries are required:

```bash
docker compose -f compose.gazebo.yaml build
./docker/prepare-display.sh
JACO_ROBOTS=1 docker compose -f compose.gazebo.yaml up
```

This uses the inherited **Gazebo Classic** backend, which reached end of life in
January 2025. It is a Humble compatibility option; a migration to modern Gazebo
is a separate follow-up. See the [student guide](docs/STUDENT_GUIDE.md) for checks
and limitations. Run one robot backend at a time.

See the [handoff validation](docs/HANDOFF_VALIDATION.md),
[known issues](docs/KNOWN_ISSUES.md), and [integration checks](docs/VALIDATION.md).
The student scope covers arm control; contact-rich grasping is not validated.

## Repository map

- `jaco_student_bringup`: common student launch with robot-count/backend selection.
- `kinova_description`: robot geometry, joints, and hardware interfaces.
- `kinova_moveit/robot_configs/j2n6s300_moveit_config`: planning, RViz, and backend launch files.
- `kinova_control`, `kinova_gazebo`: simulator controllers and world.
- `scripts/sensor_control.py`: small example mapping normalized sensor input to MoveIt goals.
- `kinova_driver`, `kinova_msgs`, `kinova_bringup`, `jaco_hardware_bringup`: optional laboratory hardware support, excluded from student images.
- `student_work/`: your team's code, mounted by `compose.dev.yaml`.
- `legacy/`: clearly separated historical ROS 1 examples.
- `docs`: student exercises and project documentation.

For physical-arm setup, use the [hardware Docker guide](docker/README.md).
The [inherited reference](UPSTREAM_REFERENCE.md) preserves the previous README,
including troubleshooting notes and upstream API information. Some inherited
examples concern other robot variants and are outside this student setup.
