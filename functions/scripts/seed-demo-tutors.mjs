import { applicationDefault, initializeApp } from "firebase-admin/app";
import { FieldValue, getFirestore } from "firebase-admin/firestore";

const projectId = process.env.GCLOUD_PROJECT ?? "tutorsearchapp-b7d46";
const apply = process.argv.includes("--apply");
const collection = "demoTutorOfferings";
const demoTutors = [
  {
    id: "demo-maria-teresa-calculo-diferencial",
    tutorName: "Maria Teresa",
    subject: "Cálculo Diferencial",
    description: "Tutora especializada en cálculo y matemáticas avanzados.",
    hourlyPrice: 250,
    modality: "Presencial",
    rating: 4.9,
    reviews: 31,
    imageAsset: "images/mariana.png",
    daysAvailable: ["Lun", "Mié"],
    timeRanges: ["Tarde"],
  },
  {
    id: "demo-mario-alberto-trejo-fisica-i",
    tutorName: "Mario Alberto Trejo",
    subject: "Física I",
    description: "Clases prácticas enfocadas en resolución de problemas.",
    hourlyPrice: 200,
    modality: "En línea",
    rating: 4.8,
    reviews: 24,
    imageAsset: "images/alejandro.png",
    daysAvailable: ["Mié"],
    timeRanges: ["Tarde", "Noche"],
  },
  {
    id: "demo-lucia-hernandez-algebra-lineal",
    tutorName: "Lucía Hernández",
    subject: "Álgebra Lineal",
    description: "Asesorías de álgebra con ejercicios paso a paso.",
    hourlyPrice: 220,
    modality: "Ambas",
    rating: 4.7,
    reviews: 17,
    imageAsset: "images/lucia.png",
    daysAvailable: ["Lun", "Vie"],
    timeRanges: ["Mañana", "Tarde"],
  },
];

if (!apply) {
  console.log(
    `Vista previa: ${demoTutors.length} perfiles de demostración se ` +
      `cargarían en ${projectId}/${collection}.`,
  );
  console.log("No se escribieron datos. Usa --apply para confirmar la carga.");
  process.exit(0);
}

initializeApp({
  credential: applicationDefault(),
  projectId,
});

const db = getFirestore();
const collectionRef = db.collection(collection);
const existingDocuments = await Promise.all(
  demoTutors.map(({ id }) => collectionRef.doc(id).get()),
);
const batch = db.batch();
demoTutors.forEach((tutor, index) => {
  const { id, ...profile } = tutor;
  const existing = existingDocuments[index].data();
  batch.set(collectionRef.doc(id), {
    ...profile,
    active: true,
    availability: [],
    bookable: false,
    createdAt: existing?.createdAt ?? FieldValue.serverTimestamp(),
    isDemo: true,
    timezoneOffsetMinutes: 0,
    updatedAt: FieldValue.serverTimestamp(),
  });
});

await batch.commit();
console.log(`Se cargaron ${demoTutors.length} perfiles de demostración en ${collection}.`);
