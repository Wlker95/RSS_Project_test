# Shared packages are built from tracked simulation sources only. Hardware
# support and its manually supplied SDK libraries are an explicit opt-in target.
FROM ros:humble-ros-base-jammy AS dependencies
SHELL ["/bin/bash", "-c"]
ENV DEBIAN_FRONTEND=noninteractive LC_NUMERIC=C
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential python3-colcon-common-extensions python3-rosdep \
    ros-humble-moveit ros-humble-rviz2 ros-humble-joint-state-publisher-gui \
    ros-humble-ros2-control ros-humble-ros2-controllers \
    ros-humble-robot-state-publisher ros-humble-xacro ros-humble-angles \
    && rm -rf /var/lib/apt/lists/*

# Simulator dependencies are independent of the workspace. Editing student
# scripts or launch configurations does not reinstall Gazebo.
FROM dependencies AS gazebo-dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    ros-humble-gazebo-ros-pkgs ros-humble-gazebo-ros2-control \
    && rm -rf /var/lib/apt/lists/*

FROM dependencies AS student
WORKDIR /ws
COPY kinova_control src/kinova_control
COPY kinova_description src/kinova_description
COPY kinova_moveit/robot_configs/j2n6s300_moveit_config src/j2n6s300_moveit_config
COPY kinova_moveit/robot_configs/dual_j2n6s300_moveit_config src/dual_j2n6s300_moveit_config
COPY jaco_student_bringup src/jaco_student_bringup
RUN source /opt/ros/humble/setup.bash && \
    colcon build --packages-up-to jaco_student_bringup --cmake-args -DCMAKE_BUILD_TYPE=Release
COPY scripts /demo/scripts
COPY config /demo/config
COPY docker/entrypoint.sh /jaco-entrypoint.sh
ENTRYPOINT ["/jaco-entrypoint.sh"]
CMD ["ros2", "launch", "jaco_student_bringup", "student.launch.py"]

FROM gazebo-dependencies AS gazebo
WORKDIR /ws
COPY --from=student /ws /ws
COPY --from=student /demo /demo
COPY kinova_gazebo src/kinova_gazebo
RUN source /opt/ros/humble/setup.bash && source /ws/install/setup.bash && \
    colcon build --packages-select kinova_gazebo --cmake-args -DCMAKE_BUILD_TYPE=Release
COPY docker/entrypoint.sh /jaco-entrypoint.sh
ENTRYPOINT ["/jaco-entrypoint.sh"]
CMD ["ros2", "launch", "jaco_student_bringup", "student.launch.py", "backend:=gazebo"]

FROM student AS hardware
RUN apt-get update && apt-get install -y --no-install-recommends \
    libusb-1.0-0 libboost-thread-dev && rm -rf /var/lib/apt/lists/*
COPY kinova_msgs src/kinova_msgs
COPY kinova_driver src/kinova_driver
# Fail before compiling if the lab-only SDK installation is incomplete.
RUN for library in USBCommLayerUbuntu USBCommandLayerUbuntu EthCommLayerUbuntu EthCommandLayerUbuntu; do \
      test -f "src/kinova_driver/lib/$(gcc -dumpmachine)/${library}.so" || \
      { echo "Missing Kinova SDK: ${library}.so. See docker/README.md. Student simulation does not require this target." >&2; exit 1; }; \
    done
COPY kinova_bringup src/kinova_bringup
COPY jaco_hardware_bringup src/jaco_hardware_bringup
RUN source /opt/ros/humble/setup.bash && source /ws/install/setup.bash && \
    colcon build --packages-up-to jaco_hardware_bringup --cmake-args -DCMAKE_BUILD_TYPE=Release --parallel-workers 2
CMD ["ros2", "launch", "jaco_hardware_bringup", "single.launch.py"]

# A bare docker build/run also defaults to student fake hardware.
FROM student AS default
