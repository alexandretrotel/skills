import { cn } from "@/lib/utils";

type CardProps = React.ComponentProps<"div"> & {
  title: string;
  description?: string;
  footer?: React.ReactNode;
};

export function Card({ title, description, footer, children, className, ...props }: CardProps) {
  return (
    <div className={cn("rounded-xl border bg-white p-6 shadow-sm", className)} {...props}>
      <div className="mb-4">
        <h3 className="text-lg font-semibold">{title}</h3>
        {description && <p className="text-sm text-gray-500">{description}</p>}
      </div>
      {children}
      {footer && <div className="mt-4 border-t pt-4">{footer}</div>}
    </div>
  );
}
