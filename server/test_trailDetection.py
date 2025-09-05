from services.trailDetectionService import TrailDetectionService

trail_id = '71259ec5-4a18-4e91-8dae-9a6ad6b40280'
trail = [[10.807524,60.0134572],[10.8075926,60.0135126],[10.8076383,60.0135673],[10.8076842,60.0136372],[10.8077789,60.0138135],[10.807848,60.0138891],[10.8079298,60.0139632],[10.8081493,60.0141429],[10.8083052,60.0142442],[10.8083486,60.0142724],[10.8084713,60.0143614],[10.8085993,60.0144508],[10.8086622,60.0144908],[10.8089055,60.0146484],[10.8090858,60.014784],[10.8093952,60.0149847],[10.8096072,60.0151359],[10.8097124,60.0152079],[10.8099583,60.0153893],[10.8100955,60.0154859],[10.8103338,60.0156411],[10.8105539,60.0157806],[10.8108031,60.0159542],[10.8109525,60.0160665],[10.811083,60.0161516],[10.8112668,60.016261],[10.8114155,60.0163557],[10.8116725,60.0165305],[10.8117831,60.016616],[10.8118506,60.0166617]]

def test_trail_detection():
    print("Testing trail detection service...")
    detected_trails = TrailDetectionService.detect_trails_for_ride_with_bounds(trail, buffer_meters=5000)
    print(f"Detected trails: {detected_trails}")

    conf = 0
    bestMatch = None
    for dt in detected_trails:
        if dt['confidence'] > conf:
            conf = dt['confidence']
            bestMatch = dt

    if bestMatch and bestMatch['trail']['id'] == trail_id:
        print(f"✓ Successfully detected the correct trail with confidence {conf:.1f}%")
    else:
        print("✗ Failed to detect the correct trail")
        if bestMatch:
            print(f"  Best match was trail {bestMatch['trail']['id']} with confidence {conf:.1f}%")
        else:
            print("  No trails detected")

if __name__ == "__main__":
    test_trail_detection()

