## Inspection Management

The application allows users to register rural inspections from a mobile device, collecting general information, geographical location, and photographic evidence.

Each inspection is identified by a unique ID and is associated with the user who registered it.

### Inspection Registration

The inspection registration process includes:

- Collecting data from the inspection form.
- Validating required fields.
- Generating a unique identifier.
- Recording the inspection date and status.
- Linking the inspection to the authenticated user.
- Storing GPS coordinates.
- Capturing and storing photographic evidence.

### GPS Location

The application uses the device's GPS to obtain the inspection location.

The following coordinates are recorded:

- Latitude.
- Longitude.

The location is obtained through the location service and added to the inspection model before the data is saved.

### Photo Management

Photographs are used as evidence for each inspection.

The storage process includes:

1. Capturing photos using the camera or selecting them from the gallery.
2. Initially storing the images on the device.
3. Linking each piece of evidence to its inspection and user.
4. Uploading photographs to Firebase Storage.
5. Saving the evidence information and download URLs in Firestore.

### Data Storage and Synchronization

The application uses Firebase to manage inspection data and photographic evidence.

**Firebase Firestore**
- Stores inspection information.
- Stores evidence records.
- Maintains relationships between users, inspections, and photographs.

**Firebase Storage**
- Stores photographic files associated with inspections.

**Local Storage**
- Keeps photographs on the device before synchronization.

The application includes connectivity and synchronization services to manage pending evidence uploads when the device regains an Internet connection.

### Project Architecture

The project is organized by responsibilities:

| Folder | Responsibility |
|---|---|
| `modules/` | Screens, controllers, and bindings for each module. |
| `data/models/` | Models representing inspections, users, and evidence. |
| `data/providers/` | Access to data sources such as Firebase. |
| `data/repositories/` | Coordination between controllers and providers. |
| `data/services/` | Specialized services for GPS, photos, connectivity, and synchronization. |
| `widgets/` | Reusable user interface components. |

### Inspection Registration Flow

The main inspection registration flow is:

`Form → Controller → Model → Repository → Provider → Firestore`

The photographic evidence flow is:

`Image Capture → Local Storage → Evidence Record → Firebase Storage → Firestore`

The location flow is:

`Permissions → GPS Service → Coordinates → Inspection Model`

This architecture keeps the user interface separate from business logic and data storage services.
