import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Timer {
        interval: 6000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        Column {
            anchors.centerIn: parent
            spacing: 24

            Image {
                source: "welcome.png"
                width: 480
                height: 224
                fillMode: Image.PreserveAspectFit
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Text {
                text: qsTr("Installing XENos Linux")
                color: "#f5e6e8"
                font.pixelSize: 24
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Text {
                text: qsTr("Arch Linux base / KDE Plasma desktop / XENos Setup")
                color: "#d49aa1"
                font.pixelSize: 14
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    Slide {
        centeredText: qsTr("XENos ships its own identity: GRUB background, Plasma wallpaper and colour scheme, branded installer and desktop tools.")
    }

    Slide {
        centeredText: qsTr("Open a terminal and try: xenos-info, xenosfetch, xenos-update. zsh with starship is the default shell.")
    }

    Slide {
        centeredText: qsTr("XENos Setup installs the system online: connect to Wi-Fi or Ethernet first. Packages are downloaded from official Arch Linux mirrors.")
    }

    Slide {
        centeredText: qsTr("When installation finishes, reboot and remove the installation medium.")
    }

    function onActivate() {
        presentation.currentSlide = 0
    }

    function onLeave() {
    }
}
