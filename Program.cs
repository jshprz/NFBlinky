using System.Device.Gpio;
using System.Diagnostics;
using System.Threading;

namespace NFBlinky
{
    public class Program
    {
        public static GpioController s_GpioController;
        public static void Main()
        {
            Debug.WriteLine("Hello from nanoFramework!");

            s_GpioController = new GpioController();
            GpioPin led = s_GpioController.OpenPin(2, PinMode.Output);

            int counter = 0;
            while (true)
            {
                if (counter % 2 == 1)
                {
                    led.Toggle();
                }
                counter++;
                Thread.Sleep(1000);
            }

            Thread.Sleep(Timeout.Infinite);
        }
    }
}
