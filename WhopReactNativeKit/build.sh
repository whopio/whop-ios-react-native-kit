#!/bin/bash

# Define variables
workspace="WhopReactNativeKit.xcworkspace"
scheme="WhopReactNativeKit"
outputDir="./output"
podsDir="./Pods"

# Declare environment variable
ENV_CONFIG=$CONFIGURATION

# Arrays of configurations and SDKs
declare -a configs
if [ -z "$ENV_CONFIG" ]; then
    configs=("Release")
else
    configs=("$ENV_CONFIG")
fi
declare -a sdks=("iphoneos" "iphonesimulator")

find "${podsDir}" -name '*.xcframework' -print0 | while read -d $'\0' file
do
    if [ "$(ls -A $file)" ]; then
        echo "Copying $file to ${outputDir}"
        rsync -a "$file" "${outputDir}"
    else
        echo "$file is empty or does not exist."
    fi
done

# Loop through configurations
for config in "${configs[@]}"; do
    # Loop through SDKs
    for sdk in "${sdks[@]}"; do
        # Define platform based on SDK
        platform=$([ "$sdk" == "iphonesimulator" ] && echo "iOS Simulator" || echo "iOS")

        # Run xcodebuild command for current configuration and SDK
        # xcodebuild \
        #     -workspace $workspace \
        #     -scheme $scheme \
        #     -destination="generic/platform=${platform}" \
        #     -configuration $config \
        #     -sdk $sdk \
        #     -archivePath "${outputDir}/${config}/${sdk}/${scheme}.xcarchive" \
        #     archive \
        #     SKIP_INSTALL=NO \
        #     BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
        #     EXCLUDED_ARCHS=i386

        mkdir -p "$outputDir/$sdk"

        # Exclude x86_64 from the simulator build — all CI runners and modern
        # Macs are arm64, so the x86_64 slice just doubles the framework size.
        excluded=""
        if [ "$sdk" == "iphonesimulator" ]; then
            excluded="x86_64"
        fi

        xcodebuild \
            -workspace "$workspace" \
            -scheme "$scheme" \
            -configuration "$config" \
            -sdk "$sdk" \
            BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
            SKIP_INSTALL=NO \
            EXCLUDED_ARCHS="$excluded" \
            -derivedDataPath "$outputDir/$sdk/DerivedData" \
            clean build

        # Now we need to use libtool to create a single static library from all the static libraries in the output directory
        # This makes the framework really big (200+ MB) but for now i think its ok. 
        # We could also individually add all the headers to the framework, and then the main app can optimize what is included in the final app build.
        baseLibDir="${outputDir}/$sdk/DerivedData/Build/Products/$config-$sdk"
        libtool -static -o "${outputDir}/$sdk/lib${scheme}.a" "${baseLibDir}"/lib${scheme}.a "${baseLibDir}"/*/*.a

        # now we copy the swiftmodules to the output directory
        cp -r "${baseLibDir}/${scheme}.swiftmodule" "${outputDir}/$sdk"
    done

    # Create xcframework
    # xcodebuild -create-xcframework \
    #     -framework "${outputDir}/${config}/iphoneos/${scheme}.xcarchive/Products/Library/Frameworks/${scheme}.framework" \
    #     -framework "${outputDir}/${config}/iphonesimulator/${scheme}.xcarchive/Products/Library/Frameworks/${scheme}.framework" \
    #     -output "${outputDir}/${scheme}-${config}.xcframework"

    # Create xcframework from *static* libraries (the sibling swiftmodules will be automatically included)
    xcodebuild -create-xcframework \
        -library "${outputDir}/iphoneos/lib${scheme}.a" \
        -library "${outputDir}/iphonesimulator/lib${scheme}.a" \
        -output "${outputDir}/${scheme}-${config}.xcframework"
done